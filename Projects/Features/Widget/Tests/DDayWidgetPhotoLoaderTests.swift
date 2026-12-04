import Core
import DDayStoreInterface
import DDayStoreTesting
import Foundation
import Testing
@testable import WidgetFeature

struct DDayWidgetPhotoLoaderTests {
  let day = WidgetSample.day(2026, 12, 10)

  func photo(_ reader: RecordingDDayStoreReader, _ id: UUID) async -> DDayWidgetPhoto? {
    await DDayWidgetPhotoLoader.photo(for: id, reader: reader, maxPixelSize: DDayWidgetPhotoLoader.maxPixelSize)
  }

  @Test("압축본이 있으면 줄여서(.full, 긴 변 800) 쓰고 썸네일은 읽지 않는다. 다른 디데이 사진도 읽지 않는다")
  func full() async throws {
    let (target, image) = WidgetSample.photoDDay(1, self.day)
    let (other, otherImage) = WidgetSample.photoDDay(2, self.day)
    let reader = RecordingDDayStoreReader(DDayStoreClientFake(
      dDays: [target, other],
      photoImages: [target.id: image, other.id: otherImage]
    ))
    let photo = try #require(await self.photo(reader, target.id))
    #expect(photo.source == .full)
    #expect(max(photo.image.width, photo.image.height) == 800)
    #expect(reader.calls == [.fetchPhoto(target.id)])
  }

  @Test("압축본이 없으면 썸네일로 (키우지 않음)")
  func missingFullFallsBackToThumbnail() async throws {
    let (target, _) = WidgetSample.photoDDay(1, self.day)
    let reader = RecordingDDayStoreReader(DDayStoreClientFake(dDays: [target]))
    let photo = try #require(await self.photo(reader, target.id))
    #expect(photo.source == .thumbnail)
    #expect(photo.image.width == 400)
    #expect(reader.calls == [.fetchPhoto(target.id), .fetchThumbnail(target.id)])
  }

  @Test("압축본이 이미지가 아니면 썸네일로")
  func invalidFullFallsBackToThumbnail() async throws {
    let (target, _) = WidgetSample.photoDDay(1, self.day)
    let reader = RecordingDDayStoreReader(DDayStoreClientFake(
      dDays: [target],
      photoImages: [target.id: Data("x".utf8)]
    ))
    let photo = try #require(await self.photo(reader, target.id))
    #expect(photo.source == .thumbnail)
  }

  @Test("압축본 읽기가 던지면 썸네일로")
  func throwingFullFallsBackToThumbnail() async throws {
    let (target, image) = WidgetSample.photoDDay(1, self.day)
    let fake = DDayStoreClientFake(dDays: [target], photoImages: [target.id: image])
    fake.failNextCall(with: .loadFailed)
    let reader = RecordingDDayStoreReader(fake)
    let photo = try #require(await self.photo(reader, target.id))
    #expect(photo.source == .thumbnail)
  }

  @Test("사진이 없으면 nil (폴더 배경)")
  func noPhoto() async {
    let target = WidgetSample.dDay(1, self.day)
    let reader = RecordingDDayStoreReader(DDayStoreClientFake(dDays: [target]))
    #expect(await self.photo(reader, target.id) == nil)
    #expect(reader.calls == [.fetchPhoto(target.id), .fetchThumbnail(target.id)])
  }

  @Test("압축본·썸네일 둘 다 이미지가 아니면 nil")
  func bothInvalid() async {
    let target = WidgetSample.dDay(
      1,
      self.day,
      photo: DDayPhoto(id: WidgetSample.id(1001), thumbnail: Data("not an image".utf8))
    )
    let reader = RecordingDDayStoreReader(DDayStoreClientFake(
      dDays: [target],
      photoImages: [target.id: Data("x".utf8)]
    ))
    #expect(await self.photo(reader, target.id) == nil)
  }

  @Test("없는 디데이면(둘 다 notFound) nil")
  func notFound() async {
    let reader = RecordingDDayStoreReader(DDayStoreClientFake())
    let id = WidgetSample.id(999)
    #expect(await self.photo(reader, id) == nil)
    #expect(reader.calls == [.fetchPhoto(id), .fetchThumbnail(id)])
  }
}
