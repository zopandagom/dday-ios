import Core
import CoreGraphics
import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers

/// 테스트 이미지 만들기. 테스트라 강제 언래핑을 쓴다.
private enum DownsamplingSample {
  /// 단색 JPEG. `orientation` 이 1 이 아니면 EXIF 방향을 넣는다.
  static func jpeg(width: Int, height: Int, orientation: Int = 1) -> Data {
    let context = CGContext(
      data: nil,
      width: width,
      height: height,
      bitsPerComponent: 8,
      bytesPerRow: 0,
      space: CGColorSpace(name: CGColorSpace.sRGB)!,
      bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
    )!
    context.setFillColor(CGColor(red: 0.2, green: 0.6, blue: 0.9, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: width, height: height))
    let data = NSMutableData()
    let destination = CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil)!
    let properties = [kCGImagePropertyOrientation: orientation] as CFDictionary
    CGImageDestinationAddImage(destination, context.makeImage()!, properties)
    _ = CGImageDestinationFinalize(destination)
    return data as Data
  }
}

struct ImageDownsamplingTests {
  @Test("2000×1333 JPEG 을 800 으로 줄이면 긴 변 800 (비율 유지)")
  func downsamplesLongSide() throws {
    let image = try #require(ImageDownsampling.downsample(
      DownsamplingSample.jpeg(width: 2000, height: 1333),
      maxPixelSize: 800
    ))
    #expect(image.width == 800)
    #expect((532 ... 534).contains(image.height))
  }

  @Test("긴 변이 maxPixelSize 보다 작으면 키우지 않는다")
  func doesNotUpscale() throws {
    let image = try #require(ImageDownsampling.downsample(
      DownsamplingSample.jpeg(width: 300, height: 200),
      maxPixelSize: 800
    ))
    #expect(image.width == 300)
    #expect(image.height == 200)
  }

  @Test("EXIF 방향 6 이면 가로세로가 바뀐 픽셀로 디코딩한다")
  func appliesOrientation() throws {
    let image = try #require(ImageDownsampling.downsample(
      DownsamplingSample.jpeg(width: 1200, height: 800, orientation: 6),
      maxPixelSize: 600
    ))
    #expect(image.width == 400)
    #expect(image.height == 600)
  }

  @Test("소스로 줄이기도 데이터로 줄이기와 같은 크기")
  func downsamplesFromSource() throws {
    let source = try #require(ImageDownsampling.makeSource(DownsamplingSample.jpeg(width: 1600, height: 1067)))
    let image = try #require(ImageDownsampling.downsample(source, maxPixelSize: 800))
    #expect(image.width == 800)
  }

  @Test("이미지가 아닌 데이터는 소스를 만들지 않는다", arguments: [
    Data(),
    Data("not an image".utf8),
  ])
  func rejectsNonImage(data: Data) {
    #expect(ImageDownsampling.makeSource(data) == nil)
    #expect(ImageDownsampling.downsample(data, maxPixelSize: 800) == nil)
  }
}
