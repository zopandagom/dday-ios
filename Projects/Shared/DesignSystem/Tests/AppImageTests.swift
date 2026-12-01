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
    guard let cgImage = image.cgImage else { return nil }
    let width = cgImage.width, height = cgImage.height
    var pixels = [UInt8](repeating: 0, count: width * height * 4)
    guard let context = CGContext(
      data: &pixels, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
      space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { return nil }
    context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
    let alpha = stride(from: 3, to: pixels.count, by: 4).map { pixels[$0] }.max() ?? 0
    return Double(alpha) / 255
  }

  @Test("없는 에셋 이름이면 빈 이미지를 준다")
  @MainActor
  func renderedImageMissingAsset() {
    #expect(RenderedImageCache.image(named: "NoSuchAsset", side: 24).size == .zero)
    #expect(RenderedImageCache.image(named: "NoSuchAsset", side: 24).size == .zero)
  }
}
