import Testing
@testable import Core

struct CalendarMonthTests {
  @Test(
    "범위 밖 연·월이면 nil (0월·13월·0년·10000년)",
    arguments: [(2026, 0), (2026, 13), (0, 1), (10000, 1)]
  )
  func invalidMonth(year: Int, month: Int) {
    #expect(CalendarMonth(year: year, month: month) == nil)
  }

  @Test("날짜를 포함한 달, 1일·마지막 날·날짜 목록")
  func containingDay() {
    let month = CalendarMonth(containing: MonthSample.day(2026, 12, 25))
    #expect(month == MonthSample.month(2026, 12))
    #expect(month.firstDay == MonthSample.day(2026, 12, 1))
    #expect(month.lastDay == MonthSample.day(2026, 12, 31))
    #expect(month.days.count == 31)
    #expect(month.days.first == month.firstDay)
    #expect(month.days.last == month.lastDay)
  }

  @Test("윤년 2월은 29일 (2028-02), 평년 2월은 28일")
  func februaryLength() {
    #expect(MonthSample.month(2028, 2).lastDay == MonthSample.day(2028, 2, 29))
    #expect(CalendarMonth(containing: MonthSample.day(2027, 2, 3)).lastDay == MonthSample.day(2027, 2, 28))
  }

  @Test("달 더하기는 해를 넘긴다 (2026-12 +1 = 2027-01, 2027-01 −1 = 2026-12)")
  func addingMonthsCrossesYear() {
    #expect(MonthSample.month(2026, 12).adding(months: 1) == MonthSample.month(2027, 1))
    #expect(MonthSample.month(2027, 1).adding(months: -1) == MonthSample.month(2026, 12))
    #expect(MonthSample.month(2026, 5).adding(months: 14) == MonthSample.month(2027, 7))
  }

  @Test("범위 끝을 넘으면 nil (1년 1월 −1, 9999년 12월 +1)")
  func addingMonthsAtBounds() {
    #expect(MonthSample.month(1, 1).adding(months: -1) == nil)
    #expect(MonthSample.month(9999, 12).adding(months: 1) == nil)
    #expect(MonthSample.month(1, 2).adding(months: -1) == MonthSample.month(1, 1))
    #expect(MonthSample.month(9999, 12).adding(months: Int.max) == nil)
  }

  @Test("contains 는 같은 연·월만")
  func contains() {
    let month = MonthSample.month(2026, 12)
    #expect(month.contains(MonthSample.day(2026, 12, 1)))
    #expect(month.contains(MonthSample.day(2026, 12, 31)))
    #expect(!month.contains(MonthSample.day(2026, 11, 30)))
    #expect(!month.contains(MonthSample.day(2027, 12, 1)))
  }

  @Test("달 순서")
  func ordering() {
    #expect(MonthSample.month(2026, 12) < MonthSample.month(2027, 1))
    #expect(MonthSample.month(2026, 1) < MonthSample.month(2026, 2))
  }
}

/// 테스트 값 만들기. 테스트라 강제 언래핑을 쓴다.
private enum MonthSample {
  static func day(_ year: Int, _ month: Int, _ day: Int) -> CalendarDay {
    CalendarDay(year: year, month: month, day: day)!
  }

  static func month(_ year: Int, _ month: Int) -> CalendarMonth {
    CalendarMonth(year: year, month: month)!
  }
}
