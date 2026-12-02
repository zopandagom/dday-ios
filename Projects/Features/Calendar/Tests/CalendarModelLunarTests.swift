import Core
import Testing
@testable import CalendarFeature

@MainActor
struct CalendarModelLunarTests {
  @Test("앱 설정이 꺼짐이면 꺼진 채 시작하고 음력이 비어 있다")
  func startsOff() {
    let harness = CalendarModelHarness()
    #expect(!harness.model.showsLunar)
    #expect(harness.model.lunarDays.isEmpty)
    harness.expectInvariants()
  }

  @Test("앱 설정이 켬이면 켜진 채 그 달 음력으로 시작한다")
  func startsOn() {
    let harness = CalendarModelHarness(showsLunar: true)
    #expect(harness.model.showsLunar)
    #expect(harness.model.lunarDays.count == 31)
    #expect(harness.preferences.setShowsLunarCount == 0)
    harness.expectInvariants()
  }

  @Test("lunarToggled: 바뀌면 남기고 음력을 다시 구한다, 같은 값은 무시")
  func toggle() {
    let harness = CalendarModelHarness()
    let model = harness.model
    model.lunarToggled(true)
    #expect(model.showsLunar)
    #expect(harness.preferences.setShowsLunarCount == 1)
    #expect(harness.preferences.lastSetShowsLunar == true)
    #expect(model.lunarDays.count == 31)
    harness.expectInvariants()
    model.lunarToggled(true)
    #expect(harness.preferences.setShowsLunarCount == 1)
    model.lunarToggled(false)
    #expect(!model.showsLunar)
    #expect(model.lunarDays.isEmpty)
    #expect(harness.preferences.setShowsLunarCount == 2)
    #expect(harness.preferences.lastSetShowsLunar == false)
    harness.expectInvariants()
  }

  @Test("이전·다음 달·밀기·연월 고르기·[오늘]으로 달이 바뀌면 음력이 새 달")
  func monthChangesRebuildLunar() {
    let harness = CalendarModelHarness(showsLunar: true)
    let model = harness.model
    model.nextMonthTapped()
    #expect(model.lunarDays.keys.allSatisfy { model.month.contains($0) })
    harness.expectInvariants()
    model.previousMonthTapped()
    harness.expectInvariants()
    model.monthSwiped(.next)
    harness.expectInvariants()
    model.monthTitleTapped()
    model.monthPickerMonthTapped(5)
    #expect(model.month == CalendarSample.month(2027, 5))
    harness.expectInvariants()
    model.todayButtonTapped()
    #expect(model.month == CalendarSample.month(2026, 12))
    harness.expectInvariants()
  }

  @Test("오늘을 다시 구해 다음 달로 넘어가도 보이는 달·음력·필터는 그대로", arguments: [false, true])
  func refreshTodayKeepsLunar(viaSceneActive: Bool) {
    let harness = CalendarModelHarness(showsLunar: true)
    let model = harness.model
    model.filterSelected(.unfiled)
    let lunarDays = model.lunarDays
    harness.today = CalendarSample.day(2027, 1, 1)
    if viaSceneActive {
      model.sceneBecameActive()
    } else {
      model.calendarDayChanged()
    }
    #expect(model.today == CalendarSample.day(2027, 1, 1))
    #expect(model.month == CalendarSample.month(2026, 12))
    #expect(model.lunarDays == lunarDays)
    #expect(model.filter == .unfiled)
    harness.expectInvariants()
  }

  @Test("알려진 값: 2027-02-07 은 음력 1.1, 2025-07-25 는 윤6.1")
  func knownValues() {
    let february = CalendarModelHarness(today: CalendarSample.day(2027, 2, 1), showsLunar: true)
    #expect(february.model.lunarDays[CalendarSample.day(2027, 2, 7)] == LunarDate(year: 2027, month: 1, day: 1))
    let july = CalendarModelHarness(today: CalendarSample.day(2025, 7, 1), showsLunar: true)
    #expect(july.model.lunarDays[CalendarSample.day(2025, 7, 25)]
      == LunarDate(year: 2025, month: 6, day: 1, isLeapMonth: true))
  }

  @Test("변환 범위: 1900-01 은 31일만, 2051-01 은 비어 있다")
  func range() {
    let start = CalendarModelHarness(today: CalendarSample.day(1900, 1, 15), showsLunar: true)
    #expect(Array(start.model.lunarDays.keys) == [CalendarSample.day(1900, 1, 31)])
    start.expectInvariants()
    let end = CalendarModelHarness(today: CalendarSample.day(2051, 1, 15), showsLunar: true)
    #expect(end.model.lunarDays.isEmpty)
    end.expectInvariants()
  }
}
