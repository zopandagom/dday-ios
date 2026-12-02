import Core
import DDayStoreInterface
import DDayStoreTesting
import Foundation
import Testing
@testable import HomeFeature

/// 기념일 보기(`timelineFilter`): 칩 토글의 즉시 반영, 한 번에 하나씩 쓰기와 합치기, 실패 되돌림·알림창, 지워진 뒤·새로 저장 뒤
/// 늦은 결과, 편집 결과·오늘 변경과의 관계 (I5·I7·I8).
@MainActor
struct DDayDetailModelTimelineFilterTests {
  @MainActor
  final class SavedRecorder { var saved: [DDay] = [] }

  let clock = TestDayClock()
  let recorder = SavedRecorder()

  let dPlus = HomeSample.dDay(1, HomeSample.solar(2025, 11, 26), countingStyle: .dPlus)
  let unavailable = HomeSample.dDay(2, .lunar(LunarDate(year: 2026, month: 6, day: 1, isLeapMonth: true)))

  static let noHundredDays = DDayTimelineFilter(showsHundredDays: false, showsAnniversaries: true)
  static let noAnniversaries = DDayTimelineFilter(showsHundredDays: true, showsAnniversaries: false)
  static let none = DDayTimelineFilter(showsHundredDays: false, showsAnniversaries: false)

  func makeModel(_ dDay: DDay, store: any DDayStoreClient) -> DDayDetailModel {
    let clock = self.clock
    let recorder = self.recorder
    return DDayDetailModel(
      dDay: dDay,
      store: store,
      today: { clock.day },
      onEditTapped: { _ in },
      onTimelineFilterSaved: { recorder.saved.append($0) }
    )
  }

  func heldStore(_ dDays: [DDay]) -> ControlledPhotoStore {
    ControlledPhotoStore(base: DDayStoreClientFake(dDays: dDays), holdsTimelineFilterWrites: true)
  }

  /// 같은 디데이에 다른 값만 바꾼 복사 (편집 결과·저장된 필터 흉내).
  func copy(
    _ dDay: DDay,
    id: UUID? = nil,
    title: String? = nil,
    schedule: DDaySchedule? = nil,
    filter: DDayTimelineFilter? = nil
  ) -> DDay {
    DDay(
      id: id ?? dDay.id,
      title: title ?? dDay.title,
      schedule: schedule ?? dDay.schedule,
      reminder: dDay.reminder,
      createdAt: dDay.createdAt,
      updatedAt: dDay.updatedAt,
      photo: dDay.photo,
      folderID: dDay.folderID,
      showsAge: dDay.showsAge,
      timelineFilter: filter ?? dDay.timelineFilter
    )
  }

  func expectedTimeline(_ dDay: DDay, _ filter: DDayTimelineFilter) -> DDayTimeline? {
    DDayTimeline(schedule: dDay.schedule, today: self.clock.day, filter: filter)
  }

  static func hasHundredDays(_ timeline: DDayTimeline?) -> Bool {
    guard let timeline else { return false }
    return timeline.rows.contains { row in
      if case .some(.milestone(.hundredDays)) = row.mark {
        return true
      }
      return false
    }
  }

  // MARK: init

  @Test("만들면 디데이의 저장된 보기로 목록을 만든다")
  func initUsesStoredFilter() {
    let dDay = self.copy(self.dPlus, filter: Self.noHundredDays)
    let model = self.makeModel(dDay, store: DDayStoreClientFake(dDays: [dDay]))

    #expect(model.timelineFilter == Self.noHundredDays)
    #expect(model.timeline?.filter == Self.noHundredDays)
    #expect(model.timeline == self.expectedTimeline(dDay, Self.noHundredDays))
    #expect(Self.hasHundredDays(model.timeline) == false)
    #expect(model.isTimelineFilterSaveFailedAlertPresented == false)
  }

  // MARK: 토글·저장

  @Test("칩을 누르면 같은 차례에 값·목록·세대가 바뀌고, 쓰기가 성공하면 콜백 한 번")
  func toggleAppliesImmediatelyAndSaves() async throws {
    let store = self.heldStore([self.dPlus])
    let model = self.makeModel(self.dPlus, store: store)
    #expect(Self.hasHundredDays(model.timeline))

    let task = try #require(model.timelineHundredDaysFilterToggled())

    #expect(model.timelineFilter == Self.noHundredDays)
    #expect(model.timeline == self.expectedTimeline(self.dPlus, Self.noHundredDays))
    #expect(Self.hasHundredDays(model.timeline) == false)
    #expect(model.timelineScrollGeneration == 1)
    try await store.waitForPendingTimelineFilters()
    #expect(store.timelineFilterCalls == [.init(id: self.dPlus.id, filter: Self.noHundredDays)])
    #expect(self.recorder.saved.isEmpty)

    let result = try await store.resumeTimelineFilterFromBase()
    await task.value

    let saved = try result.get()
    #expect(saved.timelineFilter == Self.noHundredDays)
    #expect(self.recorder.saved == [saved])
    #expect(model.timelineFilter == Self.noHundredDays)
    #expect(model.isTimelineFilterSaveFailedAlertPresented == false)
    #expect(store.timelineFilterCalls.count == 1)
  }

  @Test("[연 단위] 칩은 연 단위만 바꾼다")
  func anniversariesToggle() async throws {
    let store = ControlledPhotoStore(base: DDayStoreClientFake(dDays: [self.dPlus]))
    let model = self.makeModel(self.dPlus, store: store)

    let task = try #require(model.timelineAnniversariesFilterToggled())
    await task.value

    #expect(model.timelineFilter == Self.noAnniversaries)
    #expect(model.timeline?.filter == Self.noAnniversaries)
    #expect(store.timelineFilterCalls == [.init(id: self.dPlus.id, filter: Self.noAnniversaries)])
    #expect(self.recorder.saved.map(\.timelineFilter) == [Self.noAnniversaries])
  }

  @Test("쓰는 동안 더 누르면 화면만 바뀌고, 끝난 뒤 마지막 값으로 한 번 더 쓴다")
  func coalescesTogglesDuringWrite() async throws {
    let store = self.heldStore([self.dPlus])
    let model = self.makeModel(self.dPlus, store: store)

    let task = try #require(model.timelineHundredDaysFilterToggled())
    try await store.waitForPendingTimelineFilters()
    #expect(model.timelineAnniversariesFilterToggled() == nil)
    #expect(model.timelineFilter == Self.none)
    #expect(model.timeline?.filter == Self.none)
    #expect(model.timelineHundredDaysFilterToggled() == nil)
    #expect(model.timelineFilter == Self.noAnniversaries)
    #expect(model.timeline?.filter == Self.noAnniversaries)
    #expect(model.timelineScrollGeneration == 3)
    #expect(store.timelineFilterCalls.count == 1)

    try await store.resumeTimelineFilterFromBase()
    try await store.waitForPendingTimelineFilters()
    #expect(store.timelineFilterCalls.map(\.filter) == [Self.noHundredDays, Self.noAnniversaries])
    try await store.resumeTimelineFilterFromBase()
    await task.value

    #expect(self.recorder.saved.map(\.timelineFilter) == [Self.noHundredDays, Self.noAnniversaries])
    #expect(model.timelineFilter == Self.noAnniversaries)
    #expect(store.pendingTimelineFilterCount == 0)
  }

  @Test("쓰는 동안 되돌려 누르면(켬→끔→켬) 첫 쓰기 뒤 원래 값으로 한 번 더 쓴다")
  func revertDuringWriteWritesOriginalAgain() async throws {
    let store = self.heldStore([self.dPlus])
    let model = self.makeModel(self.dPlus, store: store)

    let task = try #require(model.timelineHundredDaysFilterToggled())
    try await store.waitForPendingTimelineFilters()
    #expect(model.timelineHundredDaysFilterToggled() == nil)
    #expect(model.timelineFilter == .all)

    try await store.resumeTimelineFilterFromBase()
    try await store.waitForPendingTimelineFilters()
    try await store.resumeTimelineFilterFromBase()
    await task.value

    #expect(store.timelineFilterCalls.map(\.filter) == [Self.noHundredDays, .all])
    #expect(self.recorder.saved.map(\.timelineFilter) == [Self.noHundredDays, .all])
    #expect(model.timelineFilter == .all)
  }
}

/// 실패 되돌림·알림창, 늦은 결과, 편집 결과·오늘 변경, 목록 없음.
@MainActor
extension DDayDetailModelTimelineFilterTests {
  // MARK: 실패

  @Test("목록 화면에서 실패하면 그동안 누른 것까지 저장된 값으로 되돌리고 알림창, 닫은 뒤 다시 누르면 새로 쓴다")
  func failureRevertsAndPresentsAlert() async throws {
    let store = self.heldStore([self.dPlus])
    let model = self.makeModel(self.dPlus, store: store)
    model.timelineRowTapped()

    let task = try #require(model.timelineHundredDaysFilterToggled())
    try await store.waitForPendingTimelineFilters()
    model.timelineAnniversariesFilterToggled()
    #expect(model.timelineScrollGeneration == 2)

    try store.resumeTimelineFilter(with: .failure(.saveFailed))
    await task.value

    #expect(model.timelineFilter == .all)
    #expect(model.timeline == self.expectedTimeline(self.dPlus, .all))
    #expect(model.timelineScrollGeneration == 3)
    #expect(model.isTimelineFilterSaveFailedAlertPresented)
    #expect(self.recorder.saved.isEmpty)
    #expect(store.timelineFilterCalls.count == 1)

    model.timelineFilterSaveFailedAlertDismissed()
    #expect(model.isTimelineFilterSaveFailedAlertPresented == false)

    let retry = try #require(model.timelineHundredDaysFilterToggled())
    try await store.waitForPendingTimelineFilters()
    try await store.resumeTimelineFilterFromBase()
    await retry.value
    #expect(store.timelineFilterCalls.map(\.filter) == [Self.noHundredDays, Self.noHundredDays])
    #expect(self.recorder.saved.map(\.timelineFilter) == [Self.noHundredDays])
  }

  @Test("쓰는 동안 저장된 값으로 되돌려 누른 뒤 그 쓰기가 실패하면 되돌림·다시 스크롤·알림창 없이 끝난다")
  func failureAfterRevertToSavedIsSilent() async throws {
    let store = self.heldStore([self.dPlus])
    let model = self.makeModel(self.dPlus, store: store)
    model.timelineRowTapped()

    let task = try #require(model.timelineHundredDaysFilterToggled())
    try await store.waitForPendingTimelineFilters()
    #expect(model.timelineHundredDaysFilterToggled() == nil)
    #expect(model.timelineFilter == .all)
    #expect(model.timelineScrollGeneration == 2)

    try store.resumeTimelineFilter(with: .failure(.saveFailed))
    await task.value

    #expect(model.timelineFilter == .all)
    #expect(model.timeline == self.expectedTimeline(self.dPlus, .all))
    #expect(model.timelineScrollGeneration == 2)
    #expect(model.isTimelineFilterSaveFailedAlertPresented == false)
    #expect(self.recorder.saved.isEmpty)
    #expect(store.timelineFilterCalls.count == 1)
    #expect(store.pendingTimelineFilterCount == 0)
  }

  @Test("목록 화면이 내려간 뒤 실패하면 값은 되돌리고 알림창은 켜지 않는다. 다시 열어도 꺼져 있다")
  func failureAfterDismissDoesNotPresentAlert() async throws {
    let store = self.heldStore([self.dPlus])
    let model = self.makeModel(self.dPlus, store: store)
    model.timelineRowTapped()

    let task = try #require(model.timelineHundredDaysFilterToggled())
    try await store.waitForPendingTimelineFilters()
    model.timelineDismissed()
    try store.resumeTimelineFilter(with: .failure(.notFound))
    await task.value

    #expect(model.timelineFilter == .all)
    #expect(model.timeline?.filter == .all)
    #expect(model.isTimelineFilterSaveFailedAlertPresented == false)
    model.timelineRowTapped()
    #expect(model.isTimelinePresented)
    #expect(model.isTimelineFilterSaveFailedAlertPresented == false)
  }

  @Test("목록 화면이 내려가면 저장 실패 알림창도 꺼진다 (되돌린 값은 그대로)")
  func dismissClearsAlert() async throws {
    let store = self.heldStore([self.dPlus])
    let model = self.makeModel(self.dPlus, store: store)
    model.timelineRowTapped()
    let task = try #require(model.timelineHundredDaysFilterToggled())
    try await store.waitForPendingTimelineFilters()
    try store.resumeTimelineFilter(with: .failure(.loadFailed))
    await task.value
    #expect(model.isTimelineFilterSaveFailedAlertPresented)

    model.timelineDismissed()

    #expect(model.isTimelineFilterSaveFailedAlertPresented == false)
    #expect(model.isTimelinePresented == false)
    #expect(model.timelineFilter == .all)
  }

  // MARK: 늦은 결과

  @Test("쓰는 동안 지워지면 결과(성공·실패)를 버린다: 콜백·되돌림·알림창 없음, 그 뒤 칩은 무시", arguments: [true, false])
  func deletedDuringWriteDropsResult(succeeds: Bool) async throws {
    let store = self.heldStore([self.dPlus])
    let model = self.makeModel(self.dPlus, store: store)
    model.timelineRowTapped()
    let task = try #require(model.timelineHundredDaysFilterToggled())
    try await store.waitForPendingTimelineFilters()

    model.dDayDeleted(id: self.dPlus.id)
    if succeeds {
      try await store.resumeTimelineFilterFromBase()
    } else {
      try store.resumeTimelineFilter(with: .failure(.notFound))
    }
    await task.value

    #expect(self.recorder.saved.isEmpty)
    #expect(model.isTimelineFilterSaveFailedAlertPresented == false)
    #expect(model.timelineFilter == Self.noHundredDays)
    #expect(model.timeline?.filter == Self.noHundredDays)
    #expect(model.timelineAnniversariesFilterToggled() == nil)
    #expect(model.timelineFilter == Self.noHundredDays)
    #expect(store.timelineFilterCalls.count == 1)
  }

  @Test("쓰는 동안 새로 저장되면 새 디데이의 보기로 바꾸고 옛 결과(성공·실패)는 버린다", arguments: [true, false])
  func savedAsNewDuringWriteDropsResult(succeeds: Bool) async throws {
    let store = self.heldStore([self.dPlus])
    let model = self.makeModel(self.dPlus, store: store)
    model.timelineRowTapped()
    let task = try #require(model.timelineHundredDaysFilterToggled())
    try await store.waitForPendingTimelineFilters()
    let generation = model.timelineScrollGeneration

    let replacement = self.copy(self.dPlus, id: HomeSample.id(50), title: "새로 저장", filter: .all)
    model.dDaySavedAsNew(replacement, replacing: self.dPlus.id)
    #expect(model.timelineFilter == .all)
    #expect(model.timeline == self.expectedTimeline(replacement, .all))
    #expect(model.timelineScrollGeneration == generation + 1)

    if succeeds {
      try await store.resumeTimelineFilterFromBase()
    } else {
      try store.resumeTimelineFilter(with: .failure(.saveFailed))
    }
    await task.value

    #expect(self.recorder.saved.isEmpty)
    #expect(model.isTimelineFilterSaveFailedAlertPresented == false)
    #expect(model.timelineFilter == .all)
    #expect(model.timelineScrollGeneration == generation + 1)
    #expect(store.timelineFilterCalls.count == 1)
  }

  @Test("새로 저장한 디데이의 보기가 지금과 같고 스케줄도 같으면 목록·세대는 그대로")
  func savedAsNewSameFilterKeepsTimeline() {
    let model = self.makeModel(self.dPlus, store: DDayStoreClientFake(dDays: [self.dPlus]))
    let before = model.timeline

    model.dDaySavedAsNew(self.copy(self.dPlus, id: HomeSample.id(50)), replacing: self.dPlus.id)

    #expect(model.timeline == before)
    #expect(model.timelineScrollGeneration == 0)
  }

  // MARK: 편집 결과·오늘 변경

  @Test("편집 결과(낡은 보기)는 보기를 바꾸지 않고, 스케줄이 바뀌어도 지금 보기로 목록을 만든다")
  func dDaySavedKeepsFilter() async throws {
    let store = ControlledPhotoStore(base: DDayStoreClientFake(dDays: [self.dPlus]))
    let model = self.makeModel(self.dPlus, store: store)
    let task = try #require(model.timelineHundredDaysFilterToggled())
    await task.value

    model.dDaySaved(self.copy(self.dPlus, title: "제목만", filter: .all))
    #expect(model.timelineFilter == Self.noHundredDays)
    #expect(model.timeline?.filter == Self.noHundredDays)
    #expect(model.dDay.title == "제목만")

    let moved = DDaySchedule(date: HomeSample.solar(2024, 1, 1), repeatRule: .none, countingStyle: .dPlus)
    model.dDaySaved(self.copy(self.dPlus, schedule: moved, filter: .all))
    #expect(model.timelineFilter == Self.noHundredDays)
    #expect(model.timeline == DDayTimeline(schedule: moved, today: self.clock.day, filter: Self.noHundredDays))
    #expect(store.timelineFilterCalls.count == 1)
  }

  @Test("오늘이 바뀌어도 지금 보기로 목록을 다시 만든다")
  func calendarDayChangedKeepsFilter() async throws {
    let store = ControlledPhotoStore(base: DDayStoreClientFake(dDays: [self.dPlus]))
    let model = self.makeModel(self.dPlus, store: store)
    let task = try #require(model.timelineAnniversariesFilterToggled())
    await task.value

    self.clock.day = HomeSample.day(2026, 11, 27)
    model.calendarDayChanged()

    #expect(model.timeline?.today == HomeSample.day(2026, 11, 27))
    #expect(model.timeline?.filter == Self.noAnniversaries)
    #expect(model.timelineFilter == Self.noAnniversaries)
  }

  // MARK: 목록 없음

  @Test("날짜를 구할 수 없어 목록이 없으면 칩은 무시한다")
  func toggleWithoutTimelineIsIgnored() {
    let store = self.heldStore([self.unavailable])
    let model = self.makeModel(self.unavailable, store: store)

    #expect(model.timeline == nil)
    #expect(model.timelineHundredDaysFilterToggled() == nil)
    #expect(model.timelineAnniversariesFilterToggled() == nil)
    #expect(model.timelineFilter == .all)
    #expect(model.timelineScrollGeneration == 0)
    #expect(store.timelineFilterCalls.isEmpty)
  }
}
