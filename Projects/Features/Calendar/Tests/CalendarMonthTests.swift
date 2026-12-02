import Core
import Testing
@testable import CalendarFeature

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
    let month = CalendarMonth(containing: CalendarSample.day(2026, 12, 25))
    #expect(month == CalendarSample.month(2026, 12))
    #expect(month.firstDay == CalendarSample.day(2026, 12, 1))
    #expect(month.lastDay == CalendarSample.day(2026, 12, 31))
    #expect(month.days.count == 31)
    #expect(month.days.first == month.firstDay)
    #expect(month.days.last == month.lastDay)
  }

  @Test("윤년 2월은 29일 (2028-02), 평년 2월은 28일")
  func februaryLength() {
    #expect(CalendarSample.month(2028, 2).lastDay == CalendarSample.day(2028, 2, 29))
    #expect(CalendarMonth(containing: CalendarSample.day(2027, 2, 3)).lastDay == CalendarSample.day(2027, 2, 28))
  }

  @Test("달 더하기는 해를 넘긴다 (2026-12 +1 = 2027-01, 2027-01 −1 = 2026-12)")
  func addingMonthsCrossesYear() {
    #expect(CalendarSample.month(2026, 12).adding(months: 1) == CalendarSample.month(2027, 1))
    #expect(CalendarSample.month(2027, 1).adding(months: -1) == CalendarSample.month(2026, 12))
    #expect(CalendarSample.month(2026, 5).adding(months: 14) == CalendarSample.month(2027, 7))
  }

  @Test("범위 끝을 넘으면 nil (1년 1월 −1, 9999년 12월 +1)")
  func addingMonthsAtBounds() {
    #expect(CalendarSample.month(1, 1).adding(months: -1) == nil)
    #expect(CalendarSample.month(9999, 12).adding(months: 1) == nil)
    #expect(CalendarSample.month(1, 2).adding(months: -1) == CalendarSample.month(1, 1))
    #expect(CalendarSample.month(9999, 12).adding(months: Int.max) == nil)
  }

  @Test("contains 는 같은 연·월만")
  func contains() {
    let month = CalendarSample.month(2026, 12)
    #expect(month.contains(CalendarSample.day(2026, 12, 1)))
    #expect(month.contains(CalendarSample.day(2026, 12, 31)))
    #expect(!month.contains(CalendarSample.day(2026, 11, 30)))
    #expect(!month.contains(CalendarSample.day(2027, 12, 1)))
  }

  @Test("달 순서")
  func ordering() {
    #expect(CalendarSample.month(2026, 12) < CalendarSample.month(2027, 1))
    #expect(CalendarSample.month(2026, 1) < CalendarSample.month(2026, 2))
  }
}
