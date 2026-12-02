import Core
import Testing
@testable import CalendarFeature

@MainActor
struct CalendarModelMonthPickerTests {
  @Test("처음에는 닫혀 있고, 열면 연도가 보이는 달의 연도다")
  func openUsesVisibleYear() {
    let harness = CalendarModelHarness()
    let model = harness.model
    #expect(!model.isMonthPickerPresented)
    model.nextMonthTapped()
    model.monthTitleTapped()
    #expect(model.isMonthPickerPresented)
    #expect(model.monthPickerYear == 2027)
    harness.expectInvariants()
  }

  @Test("열린 채 연도를 바꾼 뒤 달 제목을 다시 눌러도 연도는 그대로")
  func reopenKeepsYear() {
    let harness = CalendarModelHarness()
    let model = harness.model
    model.monthTitleTapped()
    model.monthPickerNextYearTapped()
    model.monthPickerNextYearTapped()
    #expect(model.monthPickerYear == 2028)
    model.monthTitleTapped()
    #expect(model.monthPickerYear == 2028)
    #expect(model.isMonthPickerPresented)
  }

  @Test("닫혀 있으면 연도·달 이벤트는 무시")
  func closedIgnoresEvents() {
    let harness = CalendarModelHarness()
    let model = harness.model
    model.monthPickerNextYearTapped()
    model.monthPickerPreviousYearTapped()
    #expect(model.monthPickerYear == 2026)
    model.monthPickerMonthTapped(3)
    #expect(model.month == CalendarSample.month(2026, 12))
    #expect(!model.isMonthPickerPresented)
    harness.expectInvariants()
  }

  @Test("연도는 1...9999 안에서만 바뀐다")
  func yearBounds() {
    let first = CalendarModelHarness(today: CalendarSample.day(1, 3, 1))
    first.model.monthTitleTapped()
    #expect(!first.model.monthPickerCanGoBack)
    first.model.monthPickerPreviousYearTapped()
    #expect(first.model.monthPickerYear == 1)
    #expect(first.model.monthPickerCanGoForward)
    let last = CalendarModelHarness(today: CalendarSample.day(9999, 3, 1))
    last.model.monthTitleTapped()
    #expect(!last.model.monthPickerCanGoForward)
    last.model.monthPickerNextYearTapped()
    #expect(last.model.monthPickerYear == 9999)
    #expect(last.model.monthPickerCanGoBack)
  }

  @Test("달 고르기: 닫히고 그 달로 가며 오늘 없는 달은 1일을 고른다")
  func pickOtherMonth() {
    let harness = CalendarModelHarness()
    let model = harness.model
    model.monthTitleTapped()
    model.monthPickerNextYearTapped()
    model.monthPickerMonthTapped(3)
    #expect(!model.isMonthPickerPresented)
    #expect(model.month == CalendarSample.month(2027, 3))
    #expect(model.selectedDay == CalendarSample.day(2027, 3, 1))
    harness.expectInvariants()
  }

  @Test("달 고르기: 오늘이 있는 달로 가면 오늘을 고른다")
  func pickTodayMonth() {
    let harness = CalendarModelHarness()
    let model = harness.model
    model.nextMonthTapped()
    model.nextMonthTapped()
    model.monthTitleTapped()
    #expect(model.monthPickerYear == 2027)
    model.monthPickerPreviousYearTapped()
    model.monthPickerMonthTapped(12)
    #expect(model.month == CalendarSample.month(2026, 12))
    #expect(model.selectedDay == CalendarSample.day(2026, 12, 2))
    harness.expectInvariants()
  }

  @Test("같은 달 고르기: 닫히기만 하고 고른 날은 그대로")
  func pickSameMonth() {
    let harness = CalendarModelHarness()
    let model = harness.model
    model.daySelected(CalendarSample.day(2026, 12, 25))
    model.monthTitleTapped()
    model.monthPickerMonthTapped(12)
    #expect(!model.isMonthPickerPresented)
    #expect(model.month == CalendarSample.month(2026, 12))
    #expect(model.selectedDay == CalendarSample.day(2026, 12, 25))
    harness.expectInvariants()
  }

  @Test("없는 달 번호는 무시하고 창은 열린 채")
  func invalidMonthIgnored() {
    let harness = CalendarModelHarness()
    let model = harness.model
    model.monthTitleTapped()
    model.monthPickerMonthTapped(13)
    model.monthPickerMonthTapped(0)
    #expect(model.isMonthPickerPresented)
    #expect(model.month == CalendarSample.month(2026, 12))
  }

  @Test("monthPickerDismissed 는 닫고, 두 번 불러도 같다")
  func dismissTwice() {
    let harness = CalendarModelHarness()
    let model = harness.model
    model.monthTitleTapped()
    model.monthPickerNextYearTapped()
    model.monthPickerDismissed()
    #expect(!model.isMonthPickerPresented)
    model.monthPickerDismissed()
    #expect(!model.isMonthPickerPresented)
    #expect(model.month == CalendarSample.month(2026, 12))
    // 다시 열면 보이는 달의 연도로 덮는다.
    model.monthTitleTapped()
    #expect(model.monthPickerYear == 2026)
  }

  @Test("열린 동안 결과 이벤트는 창 상태를 건드리지 않는다")
  func resultEventsKeepPicker() {
    let harness = CalendarModelHarness()
    let model = harness.model
    model.monthTitleTapped()
    model.monthPickerNextYearTapped()
    model.dDaySaved(CalendarSample.dDay(1, CalendarSample.day(2026, 12, 9)))
    model.foldersChanged(Array(CalendarSample.folders.dropLast()))
    #expect(model.isMonthPickerPresented)
    #expect(model.monthPickerYear == 2027)
    harness.expectInvariants()
  }

  // MARK: - 밀기

  @Test("밀기: 이전·다음 달과 같은 고른 날 규칙")
  func swipe() {
    let harness = CalendarModelHarness()
    let model = harness.model
    model.monthSwiped(.next)
    #expect(model.month == CalendarSample.month(2027, 1))
    #expect(model.selectedDay == CalendarSample.day(2027, 1, 1))
    harness.expectInvariants()
    model.monthSwiped(.previous)
    #expect(model.month == CalendarSample.month(2026, 12))
    #expect(model.selectedDay == CalendarSample.day(2026, 12, 2))
    model.monthSwiped(.previous)
    #expect(model.month == CalendarSample.month(2026, 11))
    #expect(model.selectedDay == CalendarSample.day(2026, 11, 1))
    harness.expectInvariants()
  }

  @Test("밀기: 1년 1월·9999년 12월에서는 무시")
  func swipeBounds() {
    let first = CalendarModelHarness(today: CalendarSample.day(1, 1, 15))
    first.model.monthSwiped(.previous)
    #expect(first.model.month == CalendarSample.month(1, 1))
    #expect(first.model.selectedDay == CalendarSample.day(1, 1, 15))
    let last = CalendarModelHarness(today: CalendarSample.day(9999, 12, 15))
    last.model.monthSwiped(.next)
    #expect(last.model.month == CalendarSample.month(9999, 12))
    #expect(last.model.selectedDay == CalendarSample.day(9999, 12, 15))
    last.expectInvariants()
  }
}
