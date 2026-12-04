import Core
import DDayStoreInterface
import DDayStoreTesting
import Foundation
import Testing
@testable import WidgetFeature

struct DDayWidgetLoaderTests {
  let now = WidgetSample.date(2026, 12, 4, hour: 15)

  func load(
    _ reader: any DDayStoreReader,
    _ selection: DDayWidgetSelection,
    photoPixelSize: Int? = DDayWidgetPhotoLoader.maxPixelSize
  ) async -> DDayWidgetLoader.Result {
    await DDayWidgetLoader.load(
      reader: reader,
      selection: selection,
      photoPixelSize: photoPixelSize,
      now: self.now,
      timeZone: WidgetSample.seoul
    )
  }

  func item(_ entry: DDayWidgetEntry) -> DDayWidgetItem? {
    guard case let .dDay(item) = entry.content else { return nil }
    return item
  }

  @Test("고르기 성공: 8개·끝나면 다시(nil), 디데이 날을 지나며 카운트가 바뀌고 모든 항목이 같은 사진")
  func specificSuccess() async throws {
    let (dDay, image) = WidgetSample.photoDDay(1, WidgetSample.day(2026, 12, 6))
    let reader = RecordingDDayStoreReader(DDayStoreClientFake(dDays: [dDay], photoImages: [dDay.id: image]))
    let result = await self.load(reader, .specific(dDay.id))
    #expect(result.entries.count == 8)
    #expect(result.reloadAfter == nil)
    let items = result.entries.compactMap(self.item)
    #expect(items.count == 8)
    #expect(items.prefix(4).map(\.status.label) == [.daysLeft(2), .daysLeft(1), .dDay, .daysPassed(1)])
    let photo = try #require(items.first?.photo)
    #expect(photo.source == .full)
    #expect(items.allSatisfy { $0.photo?.image === photo.image })
    #expect(result.entries.map(\.day) == (0 ..< 8).map { WidgetSample.day(2026, 12, 4).adding(days: $0)! })
    #expect(reader.calls == [.fetchAllWithoutPhotos, .fetchFolders, .fetchPhoto(dDay.id)])
  }

  @Test("자동에서 사흘 뒤 자정에 맨 앞 디데이가 바뀌면 그 항목에서 끊고 그 시각에 다시 (사진은 하나만)")
  func automaticChangeCutsTimeline() async throws {
    let (first, image) = WidgetSample.photoDDay(1, WidgetSample.day(2026, 12, 6))
    let (second, secondImage) = WidgetSample.photoDDay(2, WidgetSample.day(2026, 12, 20))
    let reader = RecordingDDayStoreReader(DDayStoreClientFake(
      dDays: [first, second],
      photoImages: [first.id: image, second.id: secondImage]
    ))
    let result = await self.load(reader, .automatic(folderID: nil))
    #expect(result.entries.count == 4)
    let items = result.entries.compactMap(self.item)
    #expect(items.map(\.dDay.id) == [first.id, first.id, first.id, second.id])
    let photo = try #require(items.first?.photo)
    #expect(items.prefix(3).allSatisfy { $0.photo?.image === photo.image })
    #expect(items.last?.photo == nil)
    #expect(result.reloadAfter == WidgetSample.date(2026, 12, 7))
    #expect(result.reloadAfter == result.entries.last?.date)
    #expect(reader.calls == [.fetchAllWithoutPhotos, .fetchFolders, .fetchPhoto(first.id)])
  }

  @Test("사진 크기가 없으면(잠금 화면) 8개·사진 없음·사진을 읽지 않음")
  func noPhotoForAccessory() async {
    let (first, image) = WidgetSample.photoDDay(1, WidgetSample.day(2026, 12, 6))
    let second = WidgetSample.dDay(2, WidgetSample.day(2026, 12, 20))
    let reader = RecordingDDayStoreReader(DDayStoreClientFake(dDays: [first, second], photoImages: [first.id: image]))
    let result = await self.load(reader, .automatic(folderID: nil), photoPixelSize: nil)
    #expect(result.entries.count == 8)
    #expect(result.reloadAfter == nil)
    #expect(result.entries.compactMap(self.item).allSatisfy { $0.photo == nil })
    #expect(reader.calls == [.fetchAllWithoutPhotos, .fetchFolders])
  }

  @Test("빈 상태 첫 항목이면 사진을 읽지 않고 8개")
  func emptyContentReadsNoPhoto() async {
    let reader = RecordingDDayStoreReader(DDayStoreClientFake())
    let result = await self.load(reader, .automatic(folderID: nil))
    #expect(result.entries.map(\.content) == Array(repeating: .noDDays, count: 8))
    #expect(result.reloadAfter == nil)
    #expect(reader.calls == [.fetchAllWithoutPhotos, .fetchFolders])
  }

  @Test("읽기 실패: 열 수 없음(앱 열기) 항목 하나, 15분 뒤 다시")
  func loadFailed() async {
    let fake = DDayStoreClientFake(dDays: [WidgetSample.dDay(1, WidgetSample.day(2026, 12, 6))])
    fake.failNextCall(with: .loadFailed)
    let reader = RecordingDDayStoreReader(fake)
    let result = await self.load(reader, .automatic(folderID: nil))
    #expect(result.entries.count == 1)
    #expect(result.entries.first?.content == .unavailable(.openApp))
    #expect(result.entries.first?.date == self.now)
    #expect(result.entries.first?.day == WidgetSample.day(2026, 12, 4))
    #expect(result.reloadAfter == self.now.addingTimeInterval(15 * 60))
    #expect(reader.calls == [.fetchAllWithoutPhotos, .isMigrationFailed])
  }

  @Test("이전 실패 표시가 있으면 이전 실패 문구")
  func migrationFailed() async {
    let fake = DDayStoreClientFake()
    fake.migrationFailed = true
    fake.failNextCall(with: .loadFailed)
    let result = await self.load(fake, .specific(nil))
    #expect(result.entries.map(\.content) == [.unavailable(.migrationFailed)])
    #expect(result.reloadAfter == self.now.addingTimeInterval(15 * 60))
  }

  @Test("이전 실패 표시가 있어도 읽기가 되면 그대로 보인다")
  func migrationFailedButReadable() async {
    let fake = DDayStoreClientFake()
    fake.migrationFailed = true
    let result = await self.load(fake, .specific(nil))
    #expect(result.entries.count == 8)
    #expect(result.entries.allSatisfy { $0.content == .notChosen })
  }
}
