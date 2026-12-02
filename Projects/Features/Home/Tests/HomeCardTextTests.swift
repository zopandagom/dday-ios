import Core
import Foundation
import Testing
@testable import HomeFeature

/// 목록 카드 문구(나이는 상세 헤더도 쓴다): 요일 붙은 양력 날짜, 음력의 양력 줄, D+·1일째의 지난 기간, 나이.
struct HomeCardTextTests {
  static let korean = Locale(identifier: "ko_KR")
  static let english = Locale(identifier: "en_US")

  @Test(
    "양력 날짜에 요일을 붙인다 (기기 시간대와 무관)",
    arguments: [
      (2026, 12, 2, "2026년 12월 2일(수)", "December 2, 2026 (Wed)"),
      (2027, 2, 7, "2027년 2월 7일(일)", "February 7, 2027 (Sun)"),
      (2028, 2, 29, "2028년 2월 29일(화)", "February 29, 2028 (Tue)"),
    ]
  )
  func solarWithWeekday(year: Int, month: Int, day: Int, korean: String, english: String) throws {
    let date = try DDayDate.solar(#require(CalendarDay(year: year, month: month, day: day)))
    #expect(HomeText.cardDateText(date, locale: Self.korean) == korean)
    #expect(HomeText.cardDateText(date, locale: Self.english) == english)
    #expect(HomeText.cardSolarDate(date, locale: Self.korean) == nil)
  }

  @Test("음력은 음력 날짜 그대로 두고, 아래 줄에 요일 붙은 양력 날짜")
  func lunarWithSolarLine() {
    // 음력 2027-01-01 = 양력 2027-02-07(일)
    let date = DDayDate.lunar(LunarDate(year: 2027, month: 1, day: 1))
    #expect(HomeText.cardDateText(date, locale: Self.korean) == "음력 2027년 1월 1일")
    #expect(HomeText.cardSolarDate(date, locale: Self.korean) == "(양력 2027년 2월 7일(일))")
    #expect(HomeText.cardSolarDate(date, locale: Self.english) == "(Solar February 7, 2027 (Sun))")
  }

  @Test("날짜가 없으면 안내 문구, 양력 줄 없음")
  func unavailable() {
    #expect(HomeText.cardDateText(nil, locale: Self.korean) == "지원하지 않는 날짜예요")
    #expect(HomeText.cardSolarDate(nil, locale: Self.korean) == nil)
  }

  @Test(
    "지난 기간은 0 인 년·개월·일을 뺀다",
    arguments: [
      (ElapsedPeriod(years: 1, months: 2, days: 3), "(1년 2개월 3일)", "(1 year 2 months 3 days)"),
      (ElapsedPeriod(years: 0, months: 0, days: 10), "(10일)", "(10 days)"),
      (ElapsedPeriod(years: 0, months: 1, days: 1), "(1개월 1일)", "(1 month 1 day)"),
      (ElapsedPeriod(years: 2, months: 0, days: 5), "(2년 5일)", "(2 years 5 days)"),
      (ElapsedPeriod(years: 1, months: 0, days: 0), "(1년)", "(1 year)"),
      (ElapsedPeriod(years: 0, months: 11, days: 0), "(11개월)", "(11 months)"),
      (ElapsedPeriod(years: 1234, months: 0, days: 0), "(1234년)", "(1234 years)"),
    ]
  )
  func elapsed(period: ElapsedPeriod, korean: String, english: String) {
    #expect(HomeText.elapsedText(period, locale: Self.korean) == korean)
    #expect(HomeText.elapsedText(period, locale: Self.english) == english)
  }

  @Test("지난 기간이 없거나 모두 0 이면 줄 없음")
  func noElapsed() {
    #expect(HomeText.elapsedText(nil, locale: Self.korean) == nil)
    #expect(HomeText.elapsedText(ElapsedPeriod(years: 0, months: 0, days: 0), locale: Self.korean) == nil)
  }

  @Test(
    "나이 줄: 한국어는 세는 나이와 만 나이, 영어는 만 나이만",
    arguments: [
      (DDayAge(countingAge: 45, fullAge: 44), "45세 (만 44세)", "Age 44"),
      (DDayAge(countingAge: 1, fullAge: 0), "1세 (만 0세)", "Age 0"),
      // 자릿수 구분 없음
      (DDayAge(countingAge: 1235, fullAge: 1234), "1235세 (만 1234세)", "Age 1234"),
    ]
  )
  func age(age: DDayAge, korean: String, english: String) {
    #expect(HomeText.ageText(age, locale: Self.korean) == korean)
    #expect(HomeText.ageText(age, locale: Self.english) == english)
  }

  @Test("나이가 없으면 줄 없음")
  func noAge() {
    #expect(HomeText.ageText(nil, locale: Self.korean) == nil)
    #expect(HomeText.ageText(nil, locale: Self.english) == nil)
  }
}
