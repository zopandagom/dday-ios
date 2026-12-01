import Core
import Testing
import UIKit
@testable import DesignSystem

struct AppImageTests {
  /// 큰 아이콘(빈 화면·사진 자리)은 336픽셀, 나머지는 216픽셀 (큰 이미지 커밋 방지).
  private static func expectedWidth(_ image: AppImage) -> Int {
    switch image {
    case .loadError, .filterEmpty, .photoPlaceholder: 336
    default: 216
    }
  }

  @Test("에셋 이름은 서로 다르고 폴더 아이콘 이름과 겹치지 않는다")
  func distinctNames() {
    let names = AppImage.allCases.map(\.assetName)
    #expect(Set(names).count == AppImage.allCases.count)
    #expect(Set(names).isDisjoint(with: FolderIcon.allCases.map(\.assetName)))
  }

  @Test("미분류는 FolderIconUnfiled, 나머지는 Icon 으로 시작한다")
  func namePrefixes() {
    #expect(AppImage.folderUnfiled.assetName == "FolderIconUnfiled")
    for image in AppImage.allCases where image != .folderUnfiled {
      #expect(image.assetName.hasPrefix("Icon"))
    }
  }

  @Test("에셋이 DesignSystem 번들에 있고 원래 색으로 그린다 (알파 있음, 정사각형, 정한 픽셀 크기)", arguments: AppImage.allCases)
  func assetExists(image: AppImage) throws {
    let uiImage = try #require(UIImage(named: image.assetName, in: .module, with: nil))
    #expect(uiImage.renderingMode == .alwaysOriginal)
    let cgImage = try #require(uiImage.cgImage)
    #expect(![CGImageAlphaInfo.none, .noneSkipFirst, .noneSkipLast].contains(cgImage.alphaInfo))
    #expect(cgImage.width == cgImage.height)
    #expect(cgImage.width == Self.expectedWidth(image))
  }

  @Test("resource 는 DesignSystem 번들의 같은 에셋을 가리킨다", arguments: AppImage.allCases)
  func resourcePointsToBundle(image: AppImage) {
    #expect(UIImage(resource: image.resource).cgImage?.width == Self.expectedWidth(image))
  }

  @Test("미리 그린 이미지는 주어진 크기의 원래 색 이미지다", arguments: AppImage.allCases)
  @MainActor
  func renderedImage(image: AppImage) {
    let rendered = RenderedImageCache.image(named: image.assetName, side: AppImage.toolbarSide)
    #expect(rendered.size == CGSize(width: AppImage.toolbarSide, height: AppImage.toolbarSide))
    #expect(rendered.renderingMode == .alwaysOriginal)
  }

  @Test("미리 그린 이미지 캐시는 같은 이름·크기면 같은 이미지를, 크기가 다르면 그 크기 이미지를 준다")
  @MainActor
  func renderedImageCache() {
    let name = AppImage.heart.assetName
    let first = RenderedImageCache.image(named: name, side: 24)
    #expect(RenderedImageCache.image(named: name, side: 24) === first)
    let larger = RenderedImageCache.image(named: name, side: 30)
    #expect(larger !== first)
    #expect(larger.size == CGSize(width: 30, height: 30))
  }

  @Test("흐리게 그린 이미지는 따로 캐시되고, 가장 진한 픽셀의 알파가 막힘 불투명도만큼 낮다")
  @MainActor
  func renderedImageDimmed() throws {
    let name = AppImage.heart.assetName
    let normal = RenderedImageCache.image(named: name, side: 24)
    let dimmed = RenderedImageCache.image(named: name, side: 24, dimmed: true)
    #expect(dimmed !== normal)
    #expect(RenderedImageCache.image(named: name, side: 24, dimmed: true) === dimmed)
    #expect(dimmed.renderingMode == .alwaysOriginal)
    let normalAlpha = try #require(Self.maxAlpha(of: normal))
    let dimmedAlpha = try #require(Self.maxAlpha(of: dimmed))
    #expect(normalAlpha > 0.95)
    #expect(abs(dimmedAlpha - AppTheme.disabledOpacity) < 0.02)
  }

  /// 이미지의 가장 큰 알파 (0~1). 읽지 못하면 nil.
  private static func maxAlpha(of image: UIImage) -> Double? {
    guard let pixels = self.rgbaPixels(of: image) else { return nil }
    let alpha = stride(from: 3, to: pixels.count, by: 4).map { pixels[$0] }.max() ?? 0
    return Double(alpha) / 255
  }

  /// 도형 에셋 픽셀 크기 (3x). 캡슐 245×90pt, 원 128pt.
  private static func expectedSize(_ felt: AppImage.Felt) -> (width: Int, height: Int) {
    switch felt {
    case .capsule: (735, 270)
    case .circle: (384, 384)
    }
  }

  @Test("도형 에셋 이름은 Shape 로 시작하고 서로 다르며 화면·폴더 아이콘 이름과 겹치지 않는다")
  func feltNames() {
    let names = AppImage.Felt.allCases.map(\.assetName)
    #expect(Set(names).count == AppImage.Felt.allCases.count)
    for name in names {
      #expect(name.hasPrefix("Shape"))
    }
    #expect(Set(names).isDisjoint(with: AppImage.allCases.map(\.assetName)))
    #expect(Set(names).isDisjoint(with: FolderIcon.allCases.map(\.assetName)))
  }

  @Test("도형 에셋이 DesignSystem 번들에 있고 정한 픽셀 크기·알파·원래 색이다", arguments: AppImage.Felt.allCases)
  func feltAssetExists(felt: AppImage.Felt) throws {
    let uiImage = try #require(UIImage(named: felt.assetName, in: .module, with: nil))
    #expect(uiImage.renderingMode == .alwaysOriginal)
    let cgImage = try #require(uiImage.cgImage)
    #expect(![CGImageAlphaInfo.none, .noneSkipFirst, .noneSkipLast].contains(cgImage.alphaInfo))
    let expected = Self.expectedSize(felt)
    #expect(cgImage.width == expected.width)
    #expect(cgImage.height == expected.height)
  }

  /// 색을 곱해 칠하므로(`colorMultiply`) 펠트는 무채색이고 밝아야 칠한 색이 팔레트와 맞는다 (PRODUCT §2 "디자인 에셋").
  @Test("도형 에셋은 흰 무채색이다 (불투명 픽셀의 채널 차 3/255 이하, 회색 평균 0.96~0.99)", arguments: AppImage.Felt.allCases)
  func feltAssetIsWhiteGray(felt: AppImage.Felt) throws {
    let uiImage = try #require(UIImage(named: felt.assetName, in: .module, with: nil))
    let pixels = try #require(Self.rgbaPixels(of: uiImage))
    var count = 0
    var sum = 0.0
    var maxDifference: UInt8 = 0
    for index in stride(from: 0, to: pixels.count, by: 4) where pixels[index + 3] >= 253 {
      let red = pixels[index], green = pixels[index + 1], blue = pixels[index + 2]
      maxDifference = max(maxDifference, max(red, green) - min(red, green), max(green, blue) - min(green, blue))
      sum += Double(red) + Double(green) + Double(blue)
      count += 1
    }
    #expect(count > 0)
    #expect(maxDifference <= 3)
    let mean = sum / Double(max(count, 1) * 3) / 255
    #expect((0.96 ... 0.99).contains(mean))
  }

  /// 손으로 만든 펠트 사진은 가장자리가 고르지 않아, 짧은 칩(양 끝 높이 비례, 가운데 줄임)에서 아래 가장자리 가운데가
  /// 들어가 보였다. 그래서 윤곽(알파)을 반듯한 캡슐·원으로 다듬어 넣는다 (DESIGN_ASSETS §6 PR② 결과).
  @Test("도형 에셋 윤곽은 가운데 정렬(네 변 여백 차 1px 이하)이고 캡슐 직선 구간의 위·아래 가장자리가 1px 안에서 일정하다", arguments: AppImage.Felt.allCases)
  func feltAssetOutlineIsRegular(felt: AppImage.Felt) throws {
    let uiImage = try #require(UIImage(named: felt.assetName, in: .module, with: nil))
    let cgImage = try #require(uiImage.cgImage)
    let pixels = try #require(Self.rgbaPixels(of: uiImage))
    let width = cgImage.width, height = cgImage.height
    func isOpaque(_ x: Int, _ y: Int) -> Bool {
      pixels[(y * width + x) * 4 + 3] >= 128
    }
    /// 열 `x` 의 알파 128 이상 위·아래 끝 (없으면 nil).
    func verticalExtent(_ x: Int) -> (top: Int, bottom: Int)? {
      guard let top = (0 ..< height).first(where: { isOpaque(x, $0) }),
            let bottom = (0 ..< height).last(where: { isOpaque(x, $0) }) else { return nil }
      return (top, bottom)
    }
    let columns = (0 ..< width).compactMap { x in verticalExtent(x).map { (x, $0) } }
    let left = try #require(columns.first?.0)
    let right = try #require(columns.last?.0)
    let top = try #require(columns.map(\.1.top).min())
    let bottom = try #require(columns.map(\.1.bottom).max())
    let margins = [top, left, height - 1 - bottom, width - 1 - right]
    #expect(try #require(margins.max()) - #require(margins.min()) <= 1, "여백 위·왼쪽·아래·오른쪽 \(margins)")

    guard felt == .capsule else { return }
    // 직선 구간: 양 끝 반원(반지름 = 높이/2)을 뺀 가운데.
    let radius = (bottom - top + 1) / 2
    let run = columns.filter { $0.0 >= left + radius && $0.0 <= right - radius }
    #expect(!run.isEmpty)
    let tops = run.map(\.1.top), bottoms = run.map(\.1.bottom)
    #expect(try #require(tops.max()) - #require(tops.min()) <= 1)
    #expect(try #require(bottoms.max()) - #require(bottoms.min()) <= 1)
  }

  /// 이미지의 RGBA 픽셀 (premultipliedLast, 8비트). 읽지 못하면 nil.
  private static func rgbaPixels(of image: UIImage) -> [UInt8]? {
    guard let cgImage = image.cgImage else { return nil }
    let width = cgImage.width, height = cgImage.height
    var pixels = [UInt8](repeating: 0, count: width * height * 4)
    guard let context = CGContext(
      data: &pixels, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
      space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { return nil }
    context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
    return pixels
  }

  @Test("없는 에셋 이름이면 빈 이미지를 준다")
  @MainActor
  func renderedImageMissingAsset() {
    #expect(RenderedImageCache.image(named: "NoSuchAsset", side: 24).size == .zero)
    #expect(RenderedImageCache.image(named: "NoSuchAsset", side: 24).size == .zero)
  }
}
