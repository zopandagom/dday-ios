import Testing
@testable import Core

struct CalendarMonthGridTests {
  @Test(
    "앞 빈 칸 수와 주 수: 2026-12 는 2·5주, 2026-02 는 0·4주, 2026-08 은 6·6주, 2027-02 는 1·5주",
    arguments: [(2026, 12, 2, 5), (2026, 2, 0, 4), (2026, 8, 6, 6), (2027, 2, 1, 5)]
  )
  func leadingBlanksAndWeeks(year: Int, month: Int, leading: Int, weeks: Int) {
    let grid = CalendarMonthGrid(month: MonthSample.month(year, month))
    #expect(grid.weeks.count == weeks)
    #expect(grid.weeks.allSatisfy { $0.count == 7 })
    let cells = grid.weeks.flatMap(\.self)
    #expect(cells.prefix(while: { $0 == nil }).count == leading)
  }

  @Test("nil 아닌 칸은 그 달 날짜를 순서대로 모두 담는다", arguments: [(2026, 12), (2026, 2), (2026, 8), (2028, 2)])
  func cellsAreMonthDaysInOrder(year: Int, month: Int) {
    let calendarMonth = MonthSample.month(year, month)
    let grid = CalendarMonthGrid(month: calendarMonth)
    #expect(grid.weeks.flatMap(\.self).compactMap(\.self) == calendarMonth.days)
    // 마지막 주에 날짜가 하나 이상 있다 (빈 주 없음).
    #expect(grid.weeks.last?.contains { $0 != nil } == true)
  }

  @Test("요일 번호는 JDN 으로: 2000-01-01 토요일(6), 2026-12-01 화요일(2), 2026-02-01 일요일(0)")
  func weekdayIndex() {
    #expect(CalendarMonthGrid.weekdayIndex(of: MonthSample.day(2000, 1, 1)) == 6)
    #expect(CalendarMonthGrid.weekdayIndex(of: MonthSample.day(2026, 12, 1)) == 2)
    #expect(CalendarMonthGrid.weekdayIndex(of: MonthSample.day(2026, 2, 1)) == 0)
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
