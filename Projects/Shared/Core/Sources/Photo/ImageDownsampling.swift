import CoreGraphics
import Foundation
import ImageIO

/// 이미지 데이터를 긴 변 ≤ `maxPixelSize` 로 줄여 디코딩한다 (ImageIO. 부수효과 없는 프레임워크라 Core 에 둔다).
/// 방향(EXIF)을 픽셀에 반영하고, EXIF 안의 작은 내장 썸네일을 쓰지 않으며(`FromImageAlways`), 즉시 디코딩하고,
/// 원본보다 키우지 않는다. Photo Impl(`PhotoRendering`, 편집 화면의 작업 이미지)과 위젯 사진(`DDayWidgetPhotoLoader`,
/// 압축본·썸네일을 위젯 크기로)이 같이 쓴다.
public enum ImageDownsampling {
  /// 데이터 → 이미지 소스 (`kCGImageSourceShouldCache: false`). 형식을 알 수 없거나 이미지가 0장이면 nil.
  public static func makeSource(_ data: Data) -> CGImageSource? {
    let options = [kCGImageSourceShouldCache: false] as CFDictionary
    guard let source = CGImageSourceCreateWithData(data as CFData, options),
          CGImageSourceGetType(source) != nil,
          CGImageSourceGetCount(source) > 0
    else { return nil }
    return source
  }

  /// 첫 이미지를 긴 변 ≤ `maxPixelSize` 로 디코딩한다
  /// (`FromImageAlways`·`ThumbnailMaxPixelSize`·`WithTransform`·`ShouldCacheImmediately`). 실패면 nil.
  public static func downsample(_ source: CGImageSource, maxPixelSize: Int) -> CGImage? {
    let options = [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
      kCGImageSourceCreateThumbnailWithTransform: true,
      kCGImageSourceShouldCacheImmediately: true,
    ] as CFDictionary
    return CGImageSourceCreateThumbnailAtIndex(source, 0, options)
  }

  /// `makeSource` 와 `downsample(_:maxPixelSize:)` 를 잇는다. 둘 중 하나라도 실패면 nil.
  public static func downsample(_ data: Data, maxPixelSize: Int) -> CGImage? {
    guard let source = self.makeSource(data) else { return nil }
    return self.downsample(source, maxPixelSize: maxPixelSize)
  }
}
