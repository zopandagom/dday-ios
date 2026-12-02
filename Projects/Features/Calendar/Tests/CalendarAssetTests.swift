import Core
import DesignSystem
import Testing
import UIKit
@testable import CalendarFeature

struct CalendarAssetTests {
  @Test(
    "표시 아이콘·빈 날 일러스트가 Feature 번들에 있고 알파·정사각형·정한 픽셀·원래 색이다",
    arguments: [
      (CalendarAsset.anniversaryMarker, 216),
      (CalendarAsset.hundredDaysMarker, 216),
      (CalendarAsset.emptyDay, 336),
    ]
  )
  func iconAsset(name: String, width: Int) throws {
    let image = try #require(UIImage(named: name, in: CalendarFeatureResources.bundle, with: nil))
    #expect(image.renderingMode == .alwaysOriginal)
    let cgImage = try #require(image.cgImage)
    #expect(![CGImageAlphaInfo.none, .noneSkipFirst, .noneSkipLast].contains(cgImage.alphaInfo))
    #expect(cgImage.width == width)
    #expect(cgImage.height == width)
  }

  @Test("종이는 1024×1024 불투명 이미지다")
  func paperSizeAndOpacity() throws {
    let image = try #require(UIImage(named: CalendarAsset.paper, in: CalendarFeatureResources.bundle, with: nil))
    let cgImage = try #require(image.cgImage)
    #expect(cgImage.width == 1024)
    #expect(cgImage.height == 1024)
    #expect([CGImageAlphaInfo.none, .noneSkipFirst, .noneSkipLast].contains(cgImage.alphaInfo))
  }

  /// 카드색을 곱해 칠하므로(`colorMultiply`) 무채색이고 밝아야 칠한 색이 팔레트와 맞는다.
  @Test("종이는 흰 무채색이다 (채널 차 3/255 이하, 평균 밝기 0.90~1.0)")
  func paperIsWhiteGray() throws {
    let image = try #require(UIImage(named: CalendarAsset.paper, in: CalendarFeatureResources.bundle, with: nil))
    let pixels = try #require(Self.rgbaPixels(of: image))
    var sum = 0.0
    var maxDifference: UInt8 = 0
    for index in stride(from: 0, to: pixels.count, by: 4) {
      let red = pixels[index], green = pixels[index + 1], blue = pixels[index + 2]
      maxDifference = max(maxDifference, max(red, green) - min(red, green), max(green, blue) - min(green, blue))
      sum += Double(red) + Double(green) + Double(blue)
    }
    #expect(maxDifference <= 3)
    let mean = sum / Double(max(pixels.count / 4, 1) * 3) / 255
    #expect((0.90 ... 1.0).contains(mean))
  }

  @Test("이름 4개는 서로 다르고 화면 아이콘·폴더 아이콘·도형 이름과 겹치지 않는다")
  func distinctNames() {
    let names = [
      CalendarAsset.anniversaryMarker, CalendarAsset.hundredDaysMarker, CalendarAsset.emptyDay, CalendarAsset.paper,
    ]
    #expect(Set(names).count == 4)
    #expect(Set(names).isDisjoint(with: AppImage.allCases.map(\.assetName)))
    // 폴더 아이콘 이름(`FolderIcon<Name>`)은 DesignSystem 안에서만 보여 접두로 본다.
    #expect(names.allSatisfy { !$0.hasPrefix("FolderIcon") })
    #expect(Set(names).isDisjoint(with: AppImage.Felt.allCases.map(\.assetName)))
  }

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
}
