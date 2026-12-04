import Core
import Testing
@testable import CalendarFeature

/// 위젯 날짜 칸 탭으로 받은 날: 처음 고를 날(`initialDay`)과 떠 있는 달력의 `dayRequested`.
@MainActor
struct CalendarModelDayRequestTests {
  private let newYear = CalendarSample.dDay(1, CalendarSample.day(2027, 1, 1), folderID: CalendarSample.folders[1].id)
  private let christmas = CalendarSample.dDay(2, CalendarSample.day(2026, 12, 25))

  // MARK: - initialDay

  @Test("initialDay 가 없으면 오늘의 달·오늘로 시작한다 (지금과 같다)")
  func noInitialDayStartsToday() {
    let harness = CalendarModelHarness()
    #expect(harness.model.month == CalendarSample.month(2026, 12))
    #expect(harness.model.selectedDay == CalendarSample.day(2026, 12, 2))
    harness.expectInvariants()
  }

  @Test("initialDay 를 주면 그 날의 달·그 날로 시작하고 오늘은 그대로, 항목·음력은 그 달")
  func initialDayStartsThere() {
    let harness = CalendarModelHarness(
      dDays: [self.newYear, self.christmas],
      showsLunar: true,
      initialDay: CalendarSample.day(2027, 1, 1)
    )
    let model = harness.model
    #expect(model.month == CalendarSample.month(2027, 1))
    #expect(model.selectedDay == CalendarSample.day(2027, 1, 1))
    #expect(model.today == CalendarSample.day(2026, 12, 2))
    #expect(model.selectedEntries.map(\.dDay.id) == [self.newYear.id])
    #expect(model.entriesByDay.keys.sorted() == [CalendarSample.day(2027, 1, 1)])
    #expect(model.lunarDays.count == 31)
    #expect(model.monthPickerYear == 2027)
    harness.expectInvariants()
  }

  @Test("initialDay 가 오늘의 달 안이면 그 날만 고른다")
  func initialDayInTodayMonth() {
    let harness = CalendarModelHarness(initialDay: CalendarSample.day(2026, 12, 25))
    #expect(harness.model.month == CalendarSample.month(2026, 12))
    #expect(harness.model.selectedDay == CalendarSample.day(2026, 12, 25))
    harness.expectInvariants()
  }

  @Test("initialDay 와 필터: 처음 필터 규칙(없는 폴더 → 전체)은 그대로")
  func initialDayKeepsFilterRule() {
    let folderID = CalendarSample.folders[1].id
    let harness = CalendarModelHarness(
      dDays: [self.newYear, self.christmas],
      filter: .folder(folderID),
      initialDay: CalendarSample.day(2027, 1, 1)
    )
    #expect(harness.model.filter == .folder(folderID))
    #expect(harness.model.selectedEntries.map(\.dDay.id) == [self.newYear.id])
    harness.expectInvariants()
  }

  // MARK: - dayRequested

  @Test("다른 달의 날: 그 달로 바뀌고 그 날을 고르며 항목을 다시 만든다")
  func otherMonthChangesMonth() {
    let harness = CalendarModelHarness(dDays: [self.newYear, self.christmas])
    let model = harness.model
    model.dayRequested(CalendarSample.day(2027, 1, 1))
    #expect(model.month == CalendarSample.month(2027, 1))
    #expect(model.selectedDay == CalendarSample.day(2027, 1, 1))
    #expect(model.today == CalendarSample.day(2026, 12, 2))
    #expect(model.selectedEntries.map(\.dDay.id) == [self.newYear.id])
    harness.expectInvariants()
  }

  @Test("같은 달의 날: 달은 그대로 두고 그 날만 고른다")
  func sameMonthSelectsDay() {
    let harness = CalendarModelHarness(dDays: [self.newYear, self.christmas])
    let model = harness.model
    model.dayRequested(CalendarSample.day(2026, 12, 25))
    #expect(model.month == CalendarSample.month(2026, 12))
    #expect(model.selectedDay == CalendarSample.day(2026, 12, 25))
    #expect(model.selectedEntries.map(\.dDay.id) == [self.christmas.id])
    harness.expectInvariants()
    model.dayRequested(CalendarSample.day(2026, 12, 25))
    #expect(model.selectedDay == CalendarSample.day(2026, 12, 25))
    harness.expectInvariants()
  }

  @Test("칩 필터는 그대로다")
  func keepsFilter() {
    let harness = CalendarModelHarness(dDays: [self.newYear, self.christmas], filter: .unfiled)
    let model = harness.model
    model.dayRequested(CalendarSample.day(2027, 1, 1))
    #expect(model.filter == .unfiled)
    #expect(model.selectedEntries.isEmpty)
    harness.expectInvariants()
  }

  @Test("연월 창 상태(열림·보던 연도)는 건드리지 않는다")
  func keepsMonthPickerState() {
    let harness = CalendarModelHarness()
    let model = harness.model
    model.monthTitleTapped()
    model.monthPickerNextYearTapped()
    model.monthPickerNextYearTapped()
    model.dayRequested(CalendarSample.day(2027, 3, 14))
    #expect(model.isMonthPickerPresented)
    #expect(model.monthPickerYear == 2028)
    #expect(model.month == CalendarSample.month(2027, 3))
    harness.expectInvariants()

    let closed = CalendarModelHarness()
    closed.model.dayRequested(CalendarSample.day(2027, 3, 14))
    #expect(!closed.model.isMonthPickerPresented)
    #expect(closed.model.monthPickerYear == 2026)
  }

  @Test("음력 보기가 켜져 있으면 다른 달로 갈 때 그 달 음력을 다시 구한다, 꺼져 있으면 비어 있다")
  func rebuildsLunar() {
    let harness = CalendarModelHarness(showsLunar: true)
    let model = harness.model
    model.dayRequested(CalendarSample.day(2027, 2, 10))
    #expect(model.lunarDays.count == 28)
    #expect(model.lunarDays.keys.allSatisfy { CalendarSample.month(2027, 2).contains($0) })
    harness.expectInvariants()

    let off = CalendarModelHarness()
    off.model.dayRequested(CalendarSample.day(2027, 2, 10))
    #expect(off.model.lunarDays.isEmpty)
    off.expectInvariants()
  }
}
