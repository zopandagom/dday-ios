import Core
import DDayStoreInterface
import DDayStoreTesting
import Foundation
import Testing
@testable import HomeFeature

/// `timelineFilterSaved(id:filter:)`: 상세 기념일 보기 저장 결과는 가진 디데이의 체크만 바꾼다.
extension HomeModelTests {
  static let noHundredDays = DDayTimelineFilter(showsHundredDays: false, showsAnniversaries: true)

  @Test("체크만 바뀌고 제목·스케줄·순서는 그대로, 다시 읽지 않는다")
  func timelineFilterSavedChangesOnlyFilter() async throws {
    let store = ControlledDDayStore()
    let model = self.makeModel(store: store)
    try await self.load(model, store, with: .success(HomeSample.mixed))
    let original = HomeSample.mixed[2]

    model.timelineFilterSaved(id: original.id, filter: Self.noHundredDays)

    let expected = original.withTimelineFilter(Self.noHundredDays)
    #expect(model.dDay(id: original.id) == expected)
    #expect(model.content.items?.first { $0.id == original.id }?.dDay == expected)
    #expect(model.content.ids == HomeSample.mixedOrder)
    #expect(store.fetchAllCallCount == 1)
    model.dDayTapped(id: original.id)
    #expect(self.recorder.selected == [expected])
  }

  @Test("편집 저장 뒤 늦게 온 체크 결과는 편집한 제목·날짜를 되돌리지 않는다")
  func timelineFilterSavedAfterEditKeepsEditedFields() async {
    let model = self.makeModel(store: DDayStoreClientFake(dDays: HomeSample.mixed))
    await model.onAppear()
    let edited = self.edited(HomeSample.mixed[2], title: "바뀐 제목", date: HomeSample.solar(2026, 12, 1))
    model.dDaySaved(edited)

    model.timelineFilterSaved(id: edited.id, filter: Self.noHundredDays)

    #expect(model.dDay(id: edited.id) == edited.withTimelineFilter(Self.noHundredDays))
  }

  @Test("체크 결과 뒤 늦게 온 편집 결과는 제목·날짜만 바꾸고 체크는 그대로 둔다")
  func editAfterTimelineFilterSavedKeepsFilter() async {
    let model = self.makeModel(store: DDayStoreClientFake(dDays: HomeSample.mixed))
    await model.onAppear()
    let original = HomeSample.mixed[2]
    model.timelineFilterSaved(id: original.id, filter: Self.noHundredDays)
    let edited = self.edited(original, title: "바뀐 제목", date: HomeSample.solar(2026, 12, 1)) // 체크는 옛 값(.all)

    model.dDaySaved(edited)

    #expect(model.dDay(id: original.id) == edited.withTimelineFilter(Self.noHundredDays))
    #expect(model.dDay(id: original.id)?.title == "바뀐 제목")
  }

  @Test("불러오는 중 체크 결과 뒤에 온 편집 결과도 체크를 덮지 않는다")
  func pendingEditAfterTimelineFilterSavedKeepsFilter() async throws {
    let store = ControlledDDayStore()
    let model = self.makeModel(store: store)
    let original = HomeSample.mixed[2]
    let task = Task { await model.onAppear() }
    try await store.waitForPendingFetches()
    let edited = self.edited(original, title: "바뀐 제목", date: HomeSample.solar(2026, 12, 1))

    model.timelineFilterSaved(id: original.id, filter: Self.noHundredDays)
    model.dDaySaved(edited)
    try store.resumeFetch(with: .success(HomeSample.mixed))
    await task.value

    #expect(model.dDay(id: original.id) == edited.withTimelineFilter(Self.noHundredDays))
  }

  @Test("새로 저장(새 id)은 결과의 체크 그대로다")
  func savedAsNewUsesResultFilter() async {
    let model = self.makeModel(store: DDayStoreClientFake(dDays: HomeSample.mixed))
    await model.onAppear()
    let original = HomeSample.mixed[2]
    model.timelineFilterSaved(id: original.id, filter: Self.noHundredDays)
    let replacement = HomeSample.dDay(8, HomeSample.solar(2026, 12, 1))

    model.dDaySavedAsNew(replacement, replacing: original.id)

    #expect(model.dDay(id: replacement.id)?.timelineFilter == .all)
    #expect(model.dDay(id: original.id) == nil)
  }

  @Test("없는 id 면 무시한다 (지운 디데이를 되살리지 않는다)")
  func timelineFilterSavedUnknownIDIgnored() async {
    let model = self.makeModel(store: DDayStoreClientFake(dDays: HomeSample.mixed))
    await model.onAppear()
    let id = HomeSample.id(3)
    model.dDayDeleted(id: id)

    model.timelineFilterSaved(id: id, filter: Self.noHundredDays)

    #expect(model.dDay(id: id) == nil)
    #expect(model.content.ids == HomeSample.mixedOrder.filter { $0 != id })
  }

  @Test("불러오는 중에 온 결과는 불러온 목록에 적용하고, 목록에 없으면 넣지 않는다", arguments: [false, true])
  func timelineFilterSavedDuringLoadingAppliesAfterLoad(fetchIncludesID: Bool) async throws {
    let store = ControlledDDayStore()
    let model = self.makeModel(store: store)
    let target = HomeSample.mixed[2]
    let task = Task { await model.onAppear() }
    try await store.waitForPendingFetches()

    model.timelineFilterSaved(id: target.id, filter: Self.noHundredDays)
    #expect(model.content == .loading)
    let fetched = fetchIncludesID ? HomeSample.mixed : HomeSample.mixed.filter { $0.id != target.id }
    try store.resumeFetch(with: .success(fetched))
    await task.value

    #expect(model.dDay(id: target.id) == (fetchIncludesID ? target.withTimelineFilter(Self.noHundredDays) : nil))
    #expect(model.content.items?.count == fetched.count)
    #expect(store.fetchAllCallCount == 1)
  }

  @Test("불러오기 실패 중에는 무시하고 다시 불러오지 않는다")
  func timelineFilterSavedWhenLoadFailedIgnored() async throws {
    let store = ControlledDDayStore()
    let model = self.makeModel(store: store)
    try await self.load(model, store, with: .failure(.loadFailed))

    model.timelineFilterSaved(id: HomeSample.id(3), filter: Self.noHundredDays)
    await Task.yield()

    #expect(model.content == .loadFailed)
    #expect(store.fetchAllCallCount == 1)
  }
}
