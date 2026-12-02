import Core
import DDayStoreInterface
import DDayStoreTesting
import Foundation
import Testing
@testable import HomeFeature

/// [달력으로 보기] 버튼과 App 이 달력에 넘기는 `visibleDDays`. 샘플·도우미는 HomeModelFolderTests.swift.
extension HomeModelTests {
  @Test("[달력으로 보기] 는 목록이 있을 때 콜백 한 번")
  func calendarButtonWhenLoaded() async throws {
    let (model, _) = try await self.loadedFolderModel()

    model.calendarButtonTapped()

    #expect(self.recorder.calendarTapCount == 1)
  }

  @Test("[달력으로 보기] 는 불러오는 중·실패면 무시")
  func calendarButtonIgnoredWhenNotLoaded() async throws {
    let store = ControlledDDayStore(folders: HomeSample.folders)
    let model = self.makeModel(store: store)
    model.calendarButtonTapped()

    try await self.load(model, store, with: .failure(.loadFailed))
    model.calendarButtonTapped()

    #expect(model.content == .loadFailed)
    #expect(self.recorder.calendarTapCount == 0)
  }

  @Test("visibleDDays: 불러오기 전·실패면 비어 있다")
  func visibleDDaysEmptyWhenNotLoaded() async throws {
    let store = ControlledDDayStore(folders: HomeSample.folders)
    let model = self.makeModel(store: store)
    #expect(model.visibleDDays.isEmpty)

    try await self.load(model, store, with: .failure(.loadFailed))

    #expect(model.visibleDDays.isEmpty)
  }

  @Test("visibleDDays: 칩 필터와 무관하게 fetchAll 순서의 전체")
  func visibleDDaysIgnoresFilter() async throws {
    let (model, _) = try await self.loadedFolderModel()
    #expect(model.visibleDDays == HomeModelTests.foldered)

    model.filterSelected(.folder(HomeSample.birthday.id))
    #expect(model.visibleDDays == HomeModelTests.foldered)

    model.filterSelected(.unfiled)
    #expect(model.visibleDDays == HomeModelTests.foldered)
  }

  @Test("visibleDDays: 스와이프 삭제 중인 디데이는 빠지고, 실패하면 돌아온다")
  func visibleDDaysExcludesDeleting() async throws {
    let (model, store) = try await self.loadedFolderModel()
    let id = HomeModelTests.foldered[0].id

    let task = model.deleteSwiped(id: id)
    #expect(model.visibleDDays == Array(HomeModelTests.foldered.dropFirst()))

    try await store.waitForPendingDelete(id: id)
    try store.resumeDelete(id: id, with: .failure(.saveFailed))
    await task?.value
    #expect(model.visibleDDays == HomeModelTests.foldered)
  }

  @Test("[달력으로 보기] 는 스와이프 삭제가 진행 중이면 무시하고, 끝나면 다시 알린다")
  func calendarButtonIgnoredWhileDeleting() async throws {
    let (model, store) = try await self.loadedFolderModel()
    let id = HomeModelTests.foldered[0].id

    let task = model.deleteSwiped(id: id)
    model.calendarButtonTapped()
    #expect(self.recorder.calendarTapCount == 0)

    try await store.waitForPendingDelete(id: id)
    try store.resumeDelete(id: id, with: .failure(.saveFailed))
    await task?.value
    model.calendarButtonTapped()
    #expect(self.recorder.calendarTapCount == 1)
  }

  @Test("visibleDDays: 편집 결과(저장·새로 저장·삭제)를 반영한다")
  func visibleDDaysReflectsEdits() async throws {
    let (model, _) = try await self.loadedFolderModel()
    let original = HomeModelTests.foldered[0]
    let moved = HomeSample.dDay(1, HomeSample.solar(2026, 12, 25), folderID: HomeSample.couple.id)
    #expect(moved.id == original.id)

    model.dDaySaved(moved)
    #expect(model.visibleDDays.first == moved)

    let added = HomeSample.dDay(90, HomeSample.solar(2027, 1, 1))
    model.dDaySaved(added)
    #expect(model.visibleDDays.last == added)

    let replacement = HomeSample.dDay(91, HomeSample.solar(2027, 2, 1))
    model.dDaySavedAsNew(replacement, replacing: added.id)
    #expect(!model.visibleDDays.contains { $0.id == added.id })
    #expect(model.visibleDDays.last == replacement)

    model.dDayDeleted(id: moved.id)
    #expect(!model.visibleDDays.contains { $0.id == moved.id })
  }
}
