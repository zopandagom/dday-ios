import Testing
@testable import Core

struct ElapsedPeriodTests {
  private static func day(_ year: Int, _ month: Int, _ day: Int) -> CalendarDay {
    CalendarDay(unchecked: year, month, day)
  }

  @Test(
    "시작일부터 년·개월·일",
    arguments: [
      // 같은 날
      (day(2026, 12, 2), day(2026, 12, 2), 0, 0, 0),
      // 한 달이 안 됨
      (day(2026, 11, 16), day(2026, 11, 26), 0, 0, 10),
      (day(2026, 11, 3), day(2026, 12, 2), 0, 0, 29),
      // 한 달 딱, 한 달 하고 며칠
      (day(2026, 11, 2), day(2026, 12, 2), 0, 1, 0),
      (day(2026, 10, 1), day(2026, 12, 2), 0, 2, 1),
      // 해 넘김
      (day(2025, 12, 31), day(2026, 1, 1), 0, 0, 1),
      (day(2025, 12, 2), day(2026, 12, 2), 1, 0, 0),
      (day(2024, 9, 15), day(2026, 12, 2), 2, 2, 17),
      // 그 달에 없는 날은 그 달 마지막 날로 맞춘다 (1/31 + 1개월 = 2/28)
      (day(2026, 1, 31), day(2026, 2, 28), 0, 1, 0),
      (day(2026, 1, 31), day(2026, 3, 1), 0, 1, 1),
      (day(2026, 1, 31), day(2026, 3, 31), 0, 2, 0),
      // 2/29 의 1년 = 평년 2/28
      (day(2024, 2, 29), day(2025, 2, 28), 1, 0, 0),
      (day(2024, 2, 29), day(2025, 3, 1), 1, 0, 1),
      // 끝 날짜의 날이 시작 날보다 작으면 한 달 덜 센다
      (day(2026, 3, 20), day(2026, 5, 10), 0, 1, 20),
    ]
  )
  func period(start: CalendarDay, end: CalendarDay, years: Int, months: Int, days: Int) {
    #expect(ElapsedPeriod(from: start, to: end) == ElapsedPeriod(years: years, months: months, days: days))
  }

  @Test("끝 날짜가 시작일보다 앞이면 nil")
  func endBeforeStart() {
    #expect(ElapsedPeriod(from: Self.day(2026, 12, 3), to: Self.day(2026, 12, 2)) == nil)
  }

  @Test("표현 범위 끝까지 넘치지 않는다")
  func extremeRange() {
    #expect(
      ElapsedPeriod(from: Self.day(1, 1, 1), to: Self.day(9999, 12, 31))
        == ElapsedPeriod(years: 9998, months: 11, days: 30)
    )
  }

  @Test("DDayStatus: D+·1일째는 시작 다음 날부터 지난 기간이 있고, 시작 전·당일·D-day 방식·계산 불가는 nil")
  func statusElapsed() {
    let today = Self.day(2026, 12, 2)
    func status(_ date: DDayDate, _ style: CountingStyle, _ repeatRule: RepeatRule = .none) -> DDayStatus {
      DDayStatus(schedule: DDaySchedule(date: date, repeatRule: repeatRule, countingStyle: style), today: today)
    }
    let start = DDayDate.solar(Self.day(2025, 10, 1))
    let expected = ElapsedPeriod(years: 1, months: 2, days: 1)
    #expect(status(start, .dPlus).elapsed == expected)
    #expect(status(start, .dayOne).elapsed == expected)
    // 반복 규칙은 보지 않는다
    #expect(status(start, .dPlus, .yearly).elapsed == expected)
    #expect(status(start, .dDay).elapsed == nil)
    #expect(status(start, .dDay, .yearly).elapsed == nil)
    #expect(status(.solar(today), .dPlus).elapsed == nil)
    #expect(status(.solar(today), .dayOne).elapsed == nil)
    #expect(status(.solar(Self.day(2026, 12, 3)), .dPlus).elapsed == nil)
    // 음력 주년 전이면 양력으로 바꾼 시작일부터 (음력 2026-10-07 = 양력 2026-11-15)
    #expect(
      status(.lunar(LunarDate(year: 2026, month: 10, day: 7)), .dPlus).elapsed
        == ElapsedPeriod(years: 0, months: 0, days: 17)
    )
    #expect(status(.lunar(LunarDate(year: 2051, month: 1, day: 1)), .dayOne).elapsed == nil)
  }

  @Test(
    "음력: 년은 음력 N주년 수, 개월·일은 마지막 음력 주년의 양력 날짜부터",
    arguments: [
      // 음력 2025-01-01 = 양력 2025-01-29, 음력 2026-01-01 = 양력 2026-02-17 (2025 은 윤6월이 있어 384일)
      // 1주년 당일
      (day(2026, 2, 17), 1, 0, 0),
      // 1주년 다음 날
      (day(2026, 2, 18), 1, 0, 1),
      // 1주년 전날: 양력으로는 1년이 지났지만 년으로 올리지 않는다
      (day(2026, 2, 16), 0, 12, 18),
      // 양력 1년째 날
      (day(2026, 1, 29), 0, 12, 0),
      // 주년 전, 양력 1년 전
      (day(2025, 3, 1), 0, 1, 1),
      // 2주년(음력 2027-01-01 = 양력 2027-02-07) 뒤
      (day(2027, 3, 10), 2, 1, 3),
    ]
  )
  func lunarAnniversaries(today: CalendarDay, years: Int, months: Int, days: Int) {
    let start = DDayDate.lunar(LunarDate(year: 2025, month: 1, day: 1))
    #expect(
      DDayCalculator.elapsedPeriod(since: start, today: today)
        == ElapsedPeriod(years: years, months: months, days: days)
    )
  }

  @Test("음력 윤달 시작일의 주년은 매년 반복 규칙(윤달이 없는 해는 평달)을 따른다")
  func lunarLeapMonthStart() {
    // 음력 2025-윤6-01 = 양력 2025-07-25, 2026 은 윤6월이 없어 1주년은 음력 2026-06-01 = 양력 2026-07-14
    let start = DDayDate.lunar(LunarDate(year: 2025, month: 6, day: 1, isLeapMonth: true))
    #expect(
      DDayCalculator.elapsedPeriod(since: start, today: Self.day(2026, 7, 14))
        == ElapsedPeriod(years: 1, months: 0, days: 0)
    )
  }

  @Test("양력 디데이는 ElapsedPeriod 와 같고, 시작 전·계산 불가는 nil")
  func solarAndUnavailable() {
    let today = Self.day(2026, 12, 2)
    #expect(
      DDayCalculator.elapsedPeriod(since: .solar(Self.day(2024, 2, 29)), today: today)
        == ElapsedPeriod(from: Self.day(2024, 2, 29), to: today)
    )
    #expect(DDayCalculator.elapsedPeriod(since: .solar(Self.day(2026, 12, 3)), today: today) == nil)
    #expect(DDayCalculator.elapsedPeriod(since: .lunar(LunarDate(year: 2051, month: 1, day: 1)), today: today) == nil)
  }

  @Test("음력: 다음 주년을 음력 표로 구할 수 없으면(2051년 이후) 양력으로 센다")
  func lunarBeyondTable() throws {
    // 음력 2050-01-01 의 1주년(음력 2051-01-01)은 표 범위 밖
    let lunar = LunarDate(year: 2050, month: 1, day: 1)
    let start = try #require(KoreanLunarCalendar.solarDay(from: lunar))
    let today = Self.day(2050, 12, 31)
    let expected = try #require(ElapsedPeriod(from: start, to: today))
    #expect(expected.months > 0)
    #expect(DDayCalculator.elapsedPeriod(since: .lunar(lunar), today: today) == expected)
  }
}
