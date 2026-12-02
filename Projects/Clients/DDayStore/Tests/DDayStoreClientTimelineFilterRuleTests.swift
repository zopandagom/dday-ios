import Core
import DDayStoreInterface
import DDayStoreTesting
import Foundation
import SwiftData
import Testing
@testable import DDayStoreImpl

/// 기념일 목록 보기(`DDay.timelineFilter`)의 저장 규칙. 공용 규칙은 Impl·Fake 둘 다 돌린다 (`StoreKind`).
struct DDayStoreClientTimelineFilterRuleTests {
  private static let hundredDaysOff = DDayTimelineFilter(showsHundredDays: false, showsAnniversaries: true)
  private static let bothOff = DDayTimelineFilter(showsHundredDays: false, showsAnniversaries: false)

  @Test("추가한 디데이는 둘 다 켜짐(.all)이다", arguments: StoreKind.allCases)
  func addIsAll(kind: StoreKind) async throws {
    let store = try kind.make()
    let added = try await store.add(Sample.draft())
    #expect(added.timelineFilter == .all)
    #expect(try await store.fetchAll().first?.timelineFilter == .all)
  }

  @Test(
    "updateTimelineFilter 는 보기만 바꾸고 다른 필드·생성/수정 시각·사진·폴더는 그대로이며 시각을 쓰지 않는다",
    arguments: StoreKind.allCases
  )
  func filterWriteChangesOnlyFilter(kind: StoreKind) async throws {
    let store = try await DDayStoreFolderEditingTests.storeWithDefaultFolders(kind)
    let folder = try #require(try await store.fetchFolders().first)
    var draft = DDayStoreFolderEditingTests.dDayDraft(
      "생일",
      folderID: folder.id,
      photo: .replace(Sample.cardPhoto(seed: 3))
    )
    draft.showsAge = true
    let original = try await store.add(draft)

    let updated = try await store.updateTimelineFilter(id: original.id, Self.hundredDaysOff)

    #expect(updated == Self.replacingFilter(of: original, with: Self.hundredDaysOff))
    // 화면 모델이 쓰는 `DDay.withTimelineFilter` 도 같은 규칙이다 (사진·폴더·나이가 있는 값으로 확인).
    #expect(original.withTimelineFilter(Self.hundredDaysOff) == updated)
    #expect(try await store.fetchAll() == [updated])
    // 시각을 쓰지 않았으므로 다음 추가는 처음 추가 바로 다음 시각이다 (TestClock 은 부를 때마다 +1초).
    let next = try await store.add(Sample.draft("다음"))
    #expect(next.createdAt == original.createdAt.addingTimeInterval(1))
  }

  @Test("updateTimelineFilter 뒤 편집 저장(update)은 보기를 덮지 않는다", arguments: StoreKind.allCases)
  func updateKeepsFilter(kind: StoreKind) async throws {
    let store = try kind.make()
    let original = try await store.add(Sample.draft("처음"))
    _ = try await store.updateTimelineFilter(id: original.id, Self.bothOff)

    let edited = try await store.update(id: original.id, Sample.draft("바뀜"))

    #expect(edited.title == "바뀜")
    #expect(edited.timelineFilter == Self.bothOff)
    #expect(try await store.fetchAll() == [edited])
  }

  @Test("폴더를 지워 미분류로 옮겨도 보기가 남는다", arguments: StoreKind.allCases)
  func deleteFolderKeepsFilter(kind: StoreKind) async throws {
    let store = try await DDayStoreFolderEditingTests.storeWithDefaultFolders(kind)
    let folder = try #require(try await store.fetchFolders().first)
    let added = try await store.add(DDayStoreFolderEditingTests.dDayDraft("안", folderID: folder.id))
    _ = try await store.updateTimelineFilter(id: added.id, Self.hundredDaysOff)

    _ = try await store.deleteFolder(id: folder.id, dDays: .moveToUnfiled)

    let fetched = try #require(try await store.fetchAll().first)
    #expect(fetched.folderID == nil)
    #expect(fetched.timelineFilter == Self.hundredDaysOff)
  }

  @Test("없는 id 면 notFound 이고 저장값은 그대로다", arguments: StoreKind.allCases)
  func notFound(kind: StoreKind) async throws {
    let store = try kind.make()
    let existing = try await store.add(Sample.draft())

    await #expect(throws: DDayStoreError.notFound) {
      _ = try await store.updateTimelineFilter(id: Sample.id(99), Self.bothOff)
    }
    #expect(try await store.fetchAll() == [existing])
  }

  @Test("Impl: 읽을 수 없는 행은 notFound 이고 바꾸지 않는다")
  func unreadableRowIsNotFound() async throws {
    let container = try DDayStoreClientImpl.makeContainer(isStoredInMemoryOnly: true)
    let store = DDayStoreClientImpl(openContainer: { container }, now: TestClock().next)
    let context = ModelContext(container)
    var corrupted = DDayRecordMapping.fields(
      id: Sample.id(5),
      draft: Sample.draft(),
      createdAt: Date(timeIntervalSince1970: 10),
      updatedAt: Date(timeIntervalSince1970: 10)
    )
    corrupted.repeatRule = "monthly"
    context.insert(DDayRecord(corrupted))
    try context.save()

    await #expect(throws: DDayStoreError.notFound) {
      _ = try await store.updateTimelineFilter(id: Sample.id(5), Self.bothOff)
    }
    let record = try #require(try ModelContext(container).fetch(FetchDescriptor<DDayRecord>()).first)
    #expect(record.timelineShowsHundredDays && record.timelineShowsAnniversaries)
  }

  @Test("Fake: 넣은 saveFailed 는 notFound 판정 뒤에 던지고 상태를 바꾸지 않는다")
  func fakeInjectedErrors() async throws {
    let store = DDayStoreClientFake(now: TestClock().next)
    let existing = try await store.add(Sample.draft())

    store.failNextCall(with: .saveFailed)
    await #expect(throws: DDayStoreError.notFound) {
      _ = try await store.updateTimelineFilter(id: Sample.id(99), Self.bothOff)
    }
    store.failNextCall(with: .saveFailed)
    await #expect(throws: DDayStoreError.saveFailed) {
      _ = try await store.updateTimelineFilter(id: existing.id, Self.bothOff)
    }
    store.failNextCall(with: .loadFailed)
    await #expect(throws: DDayStoreError.loadFailed) {
      _ = try await store.updateTimelineFilter(id: existing.id, Self.bothOff)
    }
    #expect(store.dDays == [existing])
  }

  private static func replacingFilter(of dDay: DDay, with filter: DDayTimelineFilter) -> DDay {
    DDay(
      id: dDay.id,
      title: dDay.title,
      schedule: dDay.schedule,
      reminder: dDay.reminder,
      createdAt: dDay.createdAt,
      updatedAt: dDay.updatedAt,
      photo: dDay.photo,
      folderID: dDay.folderID,
      showsAge: dDay.showsAge,
      timelineFilter: filter
    )
  }
}
