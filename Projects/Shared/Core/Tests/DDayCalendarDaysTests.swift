import Testing
@testable import Core

struct DDayCalendarDaysTests {
  private let today = CalendarDay(unchecked: 2026, 12, 2)

  private func day(_ year: Int, _ month: Int, _ day: Int) -> CalendarDay {
    CalendarDay(unchecked: year, month, day)
  }

  private func solar(
    _ year: Int,
    _ month: Int,
    _ day: Int,
    _ repeatRule: RepeatRule = .none,
    _ style: CountingStyle = .dDay
  ) -> DDaySchedule {
    DDaySchedule(date: .solar(self.day(year, month, day)), repeatRule: repeatRule, countingStyle: style)
  }

  /// `year` 년 `month` 월 한 달의 달력 날짜.
  private func days(
    _ schedule: DDaySchedule,
    year: Int,
    month: Int,
    anniversaries: Bool = false,
    hundredDays: Bool = false
  ) -> [DDayCalendarDay] {
    DDayCalculator.calendarDays(
      of: schedule,
      in: self.day(year, month, 1) ... self.day(year, month, CalendarDay.numberOfDays(year: year, month: month)),
      showsAnniversaries: anniversaries,
      showsHundredDays: hundredDays,
      today: self.today
    )
  }

  // MARK: - 디데이 날짜

  @Test("반복 없음 D-day: 목표일이 있는 달에만 .target 하나, 지난 날짜도 보인다")
  func nonRepeatingTarget() {
    let schedule = self.solar(2026, 12, 25)
    #expect(self.days(schedule, year: 2026, month: 12) == [DDayCalendarDay(mark: .target, day: self.day(2026, 12, 25))])
    #expect(self.days(schedule, year: 2027, month: 12).isEmpty)
    #expect(self.days(schedule, year: 2026, month: 11).isEmpty)
    let past = self.solar(2025, 3, 10)
    #expect(self.days(past, year: 2025, month: 3) == [DDayCalendarDay(mark: .target, day: self.day(2025, 3, 10))])
  }

  @Test("매년 D-day(양력): 처음 해와 그 뒤 해마다 .target, 처음 해 이전에는 없다")
  func yearlySolarTarget() {
    let schedule = self.solar(2024, 5, 10, .yearly)
    #expect(self.days(schedule, year: 2024, month: 5) == [DDayCalendarDay(mark: .target, day: self.day(2024, 5, 10))])
    #expect(self.days(schedule, year: 2030, month: 5) == [DDayCalendarDay(mark: .target, day: self.day(2030, 5, 10))])
    #expect(self.days(schedule, year: 2023, month: 5).isEmpty)
    #expect(self.days(schedule, year: 2026, month: 6).isEmpty)
  }

  @Test("매년 D-day 2/29: 평년은 2/28, 윤년은 2/29")
  func yearlyLeapDay() {
    let schedule = self.solar(2024, 2, 29, .yearly)
    #expect(self.days(schedule, year: 2025, month: 2) == [DDayCalendarDay(mark: .target, day: self.day(2025, 2, 28))])
    #expect(self.days(schedule, year: 2028, month: 2) == [DDayCalendarDay(mark: .target, day: self.day(2028, 2, 29))])
  }

  @Test("매년 D-day 음력 1/1: 2027년 양력 2/7")
  func yearlyLunarTarget() {
    let schedule = DDaySchedule(date: .lunar(LunarDate(year: 2020, month: 1, day: 1)), repeatRule: .yearly)
    #expect(self.days(schedule, year: 2027, month: 2) == [DDayCalendarDay(mark: .target, day: self.day(2027, 2, 7))])
    #expect(self.days(schedule, year: 2027, month: 1).isEmpty)
  }

  @Test("매년 D-day 음력 연말(12/29)은 다음 양력 해에 온다: 음력 2026-12-29 → 2027-02-05")
  func yearlyLunarYearEndFallsInNextSolarYear() {
    let schedule = DDaySchedule(date: .lunar(LunarDate(year: 2020, month: 12, day: 29)), repeatRule: .yearly)
    #expect(self.days(schedule, year: 2027, month: 2) == [DDayCalendarDay(mark: .target, day: self.day(2027, 2, 5))])
  }

  @Test("D+·1일째: 시작일만 .start (반복 값이 매년이어도 해마다 나오지 않는다)", arguments: [CountingStyle.dPlus, .dayOne])
  func startOnlyOnce(style: CountingStyle) {
    let schedule = self.solar(2024, 3, 1, .yearly, style)
    #expect(self.days(schedule, year: 2024, month: 3) == [DDayCalendarDay(mark: .start, day: self.day(2024, 3, 1))])
    #expect(self.days(schedule, year: 2025, month: 3).isEmpty)
  }

  // MARK: - N주년

  @Test("N주년: 켜면 시작 1년 뒤 같은 날 .years(1), 끄면 없음, 시작 해에는 없음")
  func anniversaries() {
    let schedule = self.solar(2024, 3, 1, .none, .dPlus)
    #expect(self.days(schedule, year: 2025, month: 3, anniversaries: true) == [
      DDayCalendarDay(mark: .milestone(.years(1)), day: self.day(2025, 3, 1)),
    ])
    #expect(self.days(schedule, year: 2025, month: 3, anniversaries: false).isEmpty)
    #expect(self.days(schedule, year: 2024, month: 3, anniversaries: true) == [
      DDayCalendarDay(mark: .start, day: self.day(2024, 3, 1)),
    ])
  }

  @Test("1일째 방식도 N주년은 시작일과 같은 날짜")
  func dayOneAnniversary() {
    let schedule = self.solar(2024, 3, 1, .none, .dayOne)
    #expect(self.days(schedule, year: 2026, month: 3, anniversaries: true) == [
      DDayCalendarDay(mark: .milestone(.years(2)), day: self.day(2026, 3, 1)),
    ])
  }

  @Test("매년 반복 D-day 는 N주년을 켜도 N주년이 없다 (적용되지 않는 범주)")
  func yearlyDDayHasNoAnniversary() {
    let schedule = self.solar(2024, 5, 10, .yearly)
    #expect(self.days(schedule, year: 2026, month: 5, anniversaries: true) == [
      DDayCalendarDay(mark: .target, day: self.day(2026, 5, 10)),
    ])
  }

  // MARK: - 100일 단위

  @Test(
    "100일 단위: D+ 는 시작+100일, 1일째는 +99일, D-day(반복 없음)는 목표일+100일",
    arguments: [
      (CountingStyle.dPlus, 11),
      (CountingStyle.dayOne, 10),
      (CountingStyle.dDay, 11),
    ]
  )
  func hundredDays(style: CountingStyle, expectedDay: Int) {
    let schedule = self.solar(2026, 1, 1, .none, style)
    #expect(self.days(schedule, year: 2026, month: 4, hundredDays: true) == [
      DDayCalendarDay(mark: .milestone(.hundredDays(100)), day: self.day(2026, 4, expectedDay)),
    ])
    #expect(self.days(schedule, year: 2026, month: 4, hundredDays: false).isEmpty)
  }

  @Test("시작 전 범위에는 100일 단위가 없다")
  func noHundredDaysBeforeStart() {
    let schedule = self.solar(2026, 1, 1, .none, .dPlus)
    #expect(self.days(schedule, year: 2025, month: 12, anniversaries: true, hundredDays: true).isEmpty)
  }

  @Test("같은 날의 100일 단위와 N주년은 N주년 하나: 2004-03-01 시작 → 2027-03-01 은 23주년 (D+8400 없음)")
  func anniversaryWinsOverHundredDays() {
    let schedule = self.solar(2004, 3, 1, .none, .dPlus)
    #expect(self.days(schedule, year: 2027, month: 3, anniversaries: true, hundredDays: true) == [
      DDayCalendarDay(mark: .milestone(.years(23)), day: self.day(2027, 3, 1)),
    ])
    #expect(self.days(schedule, year: 2027, month: 3, anniversaries: false, hundredDays: true) == [
      DDayCalendarDay(mark: .milestone(.hundredDays(8400)), day: self.day(2027, 3, 1)),
    ])
  }

  // MARK: - 경계

  @Test("날짜를 구할 수 없는 음력(표 범위 밖)이면 아무것도 없다")
  func unavailableLunar() {
    let schedule = DDaySchedule(date: .lunar(LunarDate(year: 2051, month: 1, day: 1)), countingStyle: .dPlus)
    #expect(self.days(schedule, year: 2051, month: 2, anniversaries: true, hundredDays: true).isEmpty)
    let yearly = DDaySchedule(date: .lunar(LunarDate(year: 1899, month: 1, day: 1)), repeatRule: .yearly)
    #expect(self.days(yearly, year: 2026, month: 2).isEmpty)
  }

  @Test("하루짜리 범위는 그 날만 본다")
  func singleDayRange() {
    let day = self.day(2027, 3, 1)
    let schedule = self.solar(2004, 3, 1, .none, .dPlus)
    let onDay = DDayCalculator.calendarDays(
      of: schedule, in: day ... day, showsAnniversaries: true, showsHundredDays: true, today: self.today
    )
    #expect(onDay == [DDayCalendarDay(mark: .milestone(.years(23)), day: day)])
    let nextDay = self.day(2027, 3, 2)
    let empty = DDayCalculator.calendarDays(
      of: schedule, in: nextDay ... nextDay, showsAnniversaries: true, showsHundredDays: true, today: self.today
    )
    #expect(empty.isEmpty)
  }

  @Test("긴 범위에서도 빠짐없이 날짜 오름차순이고 모두 범위 안이다")
  func longRangeIsSortedAndComplete() {
    let first = self.day(2026, 1, 1)
    let last = self.day(2027, 12, 31)
    let result = DDayCalculator.calendarDays(
      of: self.solar(2026, 1, 1, .none, .dPlus),
      in: first ... last,
      showsAnniversaries: true,
      showsHundredDays: true,
      today: self.today
    )
    #expect(result.map(\.day) == result.map(\.day).sorted())
    #expect(result.allSatisfy { (first ... last).contains($0.day) })
    #expect(result.map(\.mark) == [
      .start,
      .milestone(.hundredDays(100)), .milestone(.hundredDays(200)), .milestone(.hundredDays(300)),
      .milestone(.years(1)),
      .milestone(.hundredDays(400)), .milestone(.hundredDays(500)), .milestone(.hundredDays(600)),
      .milestone(.hundredDays(700)),
    ])
  }

  @Test("범위 끝(9999-12)에서 넘치지 않고 끊긴다")
  func endOfRepresentableRange() {
    #expect(self.days(self.solar(2000, 12, 25, .yearly), year: 9999, month: 12) == [
      DDayCalendarDay(mark: .target, day: self.day(9999, 12, 25)),
    ])
    #expect(self.days(self.solar(2000, 12, 25, .none, .dPlus), year: 9999, month: 12, anniversaries: true) == [
      DDayCalendarDay(mark: .milestone(.years(7999)), day: self.day(9999, 12, 25)),
    ])
    // 9999-01-01 시작의 D+400 은 표현 범위 밖이라 없다.
    #expect(self.days(self.solar(9999, 1, 1, .none, .dPlus), year: 9999, month: 12, hundredDays: true).isEmpty)
  }
}
