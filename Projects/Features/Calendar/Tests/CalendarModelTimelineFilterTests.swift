import Core
import DDayStoreInterface
import Foundation
import Testing
@testable import CalendarFeature

/// `timelineFilterSaved(id:filter:)`: 상세 기념일 보기 저장 결과는 가진 디데이의 체크만 바꾼다.
@MainActor
struct CalendarModelTimelineFilterTests {
  private static let noHundredDays = DDayTimelineFilter(showsHundredDays: false, showsAnniversaries: true)

  private let christmas = CalendarSample.dDay(
    1,
    CalendarSample.day(2026, 12, 25),
    folderID: CalendarSample.folders[4].id
  )
  private let newYear = CalendarSample.dDay(2, CalendarSample.day(2027, 1, 1))

  @Test("체크만 바뀌고 제목·스케줄·폴더·시각과 다른 디데이·점은 그대로다")
  func changesOnlyTimelineFilter() {
    let harness = CalendarModelHarness(dDays: [self.christmas, self.newYear])
    let model = harness.model
    let entryDays = model.entriesByDay.keys.sorted()

    model.timelineFilterSaved(id: self.christmas.id, filter: Self.noHundredDays)

    #expect(model.dDays == [self.christmas.withTimelineFilter(Self.noHundredDays), self.newYear])
    let changed = model.dDays[0]
    #expect(changed.title == self.christmas.title)
    #expect(changed.schedule == self.christmas.schedule)
    #expect(changed.folderID == self.christmas.folderID)
    #expect(changed.updatedAt == self.christmas.updatedAt)
    #expect(model.entriesByDay.keys.sorted() == entryDays)
    harness.expectInvariants()
  }

  @Test("편집 저장 뒤 늦게 온 체크 결과는 편집한 제목·날짜를 되돌리지 않는다")
  func lateResultKeepsEditedFields() {
    let harness = CalendarModelHarness(dDays: [self.christmas])
    let model = harness.model
    let edited = CalendarSample.dDay(1, CalendarSample.day(2026, 12, 24), folderID: self.christmas.folderID)
    model.dDaySaved(edited)

    model.timelineFilterSaved(id: self.christmas.id, filter: Self.noHundredDays)

    #expect(model.dDays == [edited.withTimelineFilter(Self.noHundredDays)])
    #expect(model.entriesByDay[CalendarSample.day(2026, 12, 24)] != nil)
    #expect(model.entriesByDay[CalendarSample.day(2026, 12, 25)] == nil)
    harness.expectInvariants()
  }

  @Test("체크 결과 뒤 늦게 온 편집 결과는 제목·날짜만 바꾸고 체크는 그대로 둔다")
  func editAfterResultKeepsFilter() {
    let harness = CalendarModelHarness(dDays: [self.christmas])
    let model = harness.model
    model.timelineFilterSaved(id: self.christmas.id, filter: Self.noHundredDays)
    let edited = CalendarSample.dDay(1, CalendarSample.day(2026, 12, 24), folderID: self.christmas.folderID)

    model.dDaySaved(edited)

    #expect(model.dDays == [edited.withTimelineFilter(Self.noHundredDays)])
    harness.expectInvariants()
  }

  @Test("새로 저장(새 id)은 결과의 체크 그대로다")
  func savedAsNewUsesResultFilter() {
    let harness = CalendarModelHarness(dDays: [self.christmas])
    let model = harness.model
    model.timelineFilterSaved(id: self.christmas.id, filter: Self.noHundredDays)
    let replacement = CalendarSample.dDay(5, CalendarSample.day(2026, 12, 20))

    model.dDaySavedAsNew(replacement, replacing: self.christmas.id)

    #expect(model.dDays == [replacement])
    harness.expectInvariants()
  }

  @Test("없는 id 면 무시한다 (지운 디데이를 되살리지 않는다)")
  func unknownIDIgnored() {
    let harness = CalendarModelHarness(dDays: [self.christmas, self.newYear])
    let model = harness.model
    model.dDayDeleted(id: self.christmas.id)

    model.timelineFilterSaved(id: self.christmas.id, filter: Self.noHundredDays)

    #expect(model.dDays == [self.newYear])
    harness.expectInvariants()
  }
}
