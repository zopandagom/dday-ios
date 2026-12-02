import Testing
@testable import Core

struct DDayAgeTests {
  private static func day(_ year: Int, _ month: Int, _ day: Int) -> CalendarDay {
    CalendarDay(unchecked: year, month, day)
  }

  @Test(
    "세는 나이는 연도 차 + 1, 만 나이는 올해 생일이 지났거나 오늘이면 연도 차",
    arguments: [
      (day(1982, 3, 14), day(2026, 12, 2), 45, 44),
      (day(1981, 12, 2), day(2026, 12, 2), 46, 45),
      (day(1981, 12, 3), day(2026, 12, 2), 46, 44),
      (day(1981, 12, 1), day(2026, 12, 2), 46, 45),
    ]
  )
  func ages(birthday: CalendarDay, today: CalendarDay, countingAge: Int, fullAge: Int) {
    #expect(DDayAge(birthday: birthday, today: today) == DDayAge(countingAge: countingAge, fullAge: fullAge))
  }

  @Test("태어난 날이 오늘이면 1세 (만 0세)")
  func bornToday() {
    let today = Self.day(2026, 12, 2)
    #expect(DDayAge(birthday: today, today: today) == DDayAge(countingAge: 1, fullAge: 0))
  }

  @Test("해를 넘긴 다음 날: 세는 나이 2, 만 0")
  func nextDayAcrossYear() {
    #expect(
      DDayAge(birthday: Self.day(2025, 12, 31), today: Self.day(2026, 1, 1))
        == DDayAge(countingAge: 2, fullAge: 0)
    )
  }

  @Test("2/29 생은 평년 2/28 까지 그대로, 3/1 부터 한 살")
  func leapDayBirthday() {
    let birthday = Self.day(2024, 2, 29)
    #expect(DDayAge(birthday: birthday, today: Self.day(2025, 2, 28))?.fullAge == 0)
    #expect(DDayAge(birthday: birthday, today: Self.day(2025, 3, 1))?.fullAge == 1)
    #expect(DDayAge(birthday: birthday, today: Self.day(2028, 2, 29))?.fullAge == 4)
  }

  @Test("생일이 오늘보다 뒤면 nil")
  func futureBirthday() {
    let today = Self.day(2026, 12, 2)
    #expect(DDayAge(birthday: Self.day(2026, 12, 3), today: today) == nil)
    #expect(DDayAge(birthday: Self.day(2027, 1, 1), today: today) == nil)
  }

  @Test("음력은 그 음력 날짜의 양력을 생일로 본다")
  func lunarBirthday() {
    // 음력 2027-01-01 = 양력 2027-02-07
    let birthDate = DDayDate.lunar(LunarDate(year: 2027, month: 1, day: 1, isLeapMonth: false))
    #expect(DDayAge(birthDate: birthDate, today: Self.day(2030, 2, 6)) == DDayAge(countingAge: 4, fullAge: 2))
    #expect(DDayAge(birthDate: birthDate, today: Self.day(2030, 2, 7)) == DDayAge(countingAge: 4, fullAge: 3))
  }

  @Test("양력은 그 날을 생일로 본다")
  func solarBirthDate() {
    #expect(
      DDayAge(birthDate: .solar(Self.day(2000, 3, 14)), today: Self.day(2026, 12, 2))
        == DDayAge(countingAge: 27, fullAge: 26)
    )
  }

  @Test("음력 표 범위 밖이면 nil")
  func lunarOutsideTable() {
    let birthDate = DDayDate.lunar(LunarDate(year: 1899, month: 1, day: 1, isLeapMonth: false))
    #expect(DDayAge(birthDate: birthDate, today: Self.day(2026, 12, 2)) == nil)
  }
}
