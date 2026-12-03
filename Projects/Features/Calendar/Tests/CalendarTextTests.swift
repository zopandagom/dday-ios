import Core
import Foundation
import Testing
@testable import CalendarFeature

struct CalendarTextTests {
  static let korean = Locale(identifier: "ko_KR")
  static let english = Locale(identifier: "en_US")

  func text(_ resource: LocalizedStringResource, _ locale: Locale) -> String {
    CalendarText.localized(resource, locale: locale)
  }

  @Test(
    "항목 종류 문구 (ko·en)",
    arguments: [
      (CalendarEntryKind.target, "D-day", "D-Day"),
      (.start, "시작일", "Start date"),
      (.anniversary(years: 1), "1주년", "1-year anniversary"),
      (.daysSince(1000), "D+1000", "D+1000"),
      (.dayCount(100), "100일째", "Day 100"),
    ]
  )
  func kind(kind: CalendarEntryKind, korean: String, english: String) {
    #expect(self.text(CalendarText.kind(kind), Self.korean) == korean)
    #expect(self.text(CalendarText.kind(kind), Self.english) == english)
  }

  @Test("달 제목: 2026년 12월 / December 2026 (자릿수 구분 없음)")
  func monthTitle() {
    let month = CalendarSample.month(2026, 12)
    #expect(CalendarText.monthTitle(month, locale: Self.korean) == "2026년 12월")
    #expect(CalendarText.monthTitle(month, locale: Self.english) == "December 2026")
  }

  @Test("1582년 이전 달도 앞으로 늘린 그레고리력 숫자 그대로 (1500년 3월)")
  func monthTitleBeforeGregorianReform() {
    let month = CalendarSample.month(1500, 3)
    #expect(CalendarText.monthTitle(month, locale: Self.korean) == "1500년 3월")
    #expect(CalendarText.monthTitle(month, locale: Self.english) == "March 1500")
  }

  @Test("고른 날 머리: 12월 25일 (금) / Fri, December 25")
  func dayHeader() {
    let day = CalendarSample.day(2026, 12, 25)
    #expect(CalendarText.dayHeader(day, locale: Self.korean) == "12월 25일 (금)")
    #expect(CalendarText.dayHeader(day, locale: Self.english) == "Fri, December 25")
  }

  @Test(
    "날짜 칸 VoiceOver 라벨: 오늘 여부와 개수(0·1·2)",
    arguments: [
      (0, false, "12월 25일 금요일", "Friday, December 25"),
      (1, false, "12월 25일 금요일, 디데이 1개", "Friday, December 25, 1 D-Day"),
      (2, true, "오늘, 12월 25일 금요일, 디데이 2개", "Today, Friday, December 25, 2 D-Days"),
      (0, true, "오늘, 12월 25일 금요일", "Today, Friday, December 25"),
    ]
  )
  func dayAccessibilityLabel(count: Int, isToday: Bool, korean: String, english: String) {
    let day = CalendarSample.day(2026, 12, 25)
    #expect(CalendarText.dayAccessibilityLabel(day, entryCount: count, isToday: isToday, locale: Self.korean) == korean)
    #expect(CalendarText
      .dayAccessibilityLabel(day, entryCount: count, isToday: isToday, locale: Self.english) == english)
  }

  @Test("요일 머리 7개는 일요일부터")
  func weekdays() {
    #expect(CalendarText.weekdays.map { self.text($0, Self.korean) } == ["일", "월", "화", "수", "목", "금", "토"])
    #expect(CalendarText.weekdays.map { self.text($0, Self.english) } == ["S", "M", "T", "W", "T", "F", "S"])
  }

  @Test(
    "화면 문구 (ko·en)",
    arguments: [
      (CalendarText.title, "달력", "Calendar"),
      (CalendarText.today, "오늘", "Today"),
      (CalendarText.previousMonth, "이전 달", "Previous Month"),
      (CalendarText.nextMonth, "다음 달", "Next Month"),
      (CalendarText.emptyTitle, "이 날은 디데이가 없어요", "Nothing on This Day"),
      (CalendarText.emptyMessage, "다른 날을 골라 보세요", "Pick another day"),
    ]
  )
  func screenTexts(resource: LocalizedStringResource, korean: String, english: String) {
    #expect(self.text(resource, Self.korean) == korean)
    #expect(self.text(resource, Self.english) == english)
  }

  @Test("새 화면 문구 (ko·en)", arguments: [
    (CalendarText.filterAll, "전체", "All"),
    (CalendarText.addOnDay, "이 날 추가", "Add on This Day"),
    (CalendarText.lunarToggle, "음력 보기", "Show Lunar Dates"),
    (CalendarText.monthPickerHint, "연도와 달을 고릅니다", "Choose a year and month"),
    (CalendarText.previousYear, "이전 해", "Previous Year"),
    (CalendarText.nextYear, "다음 해", "Next Year"),
  ])
  func newScreenTexts(resource: LocalizedStringResource, korean: String, english: String) {
    #expect(self.text(resource, Self.korean) == korean)
    #expect(self.text(resource, Self.english) == english)
  }

  @Test("[이 날 추가] VoiceOver 라벨")
  func addOnDayAccessibility() {
    let day = CalendarSample.day(2026, 12, 25)
    #expect(CalendarText.addOnDayAccessibility(day, locale: Self.korean) == "12월 25일 (금)에 디데이 추가")
    #expect(CalendarText.addOnDayAccessibility(day, locale: Self.english) == "Add D-Day on Fri, December 25")
  }

  @Test("연월 창 연도 제목 (자릿수 구분 없음)")
  func pickerYearTitle() {
    #expect(CalendarText.pickerYearTitle(2026, locale: Self.korean) == "2026년")
    #expect(CalendarText.pickerYearTitle(2026, locale: Self.english) == "2026")
  }

  @Test("연월 창 달 이름 12개")
  func monthShort() {
    #expect((1 ... 12).map { CalendarText.monthShort($0, locale: Self.korean) } == (1 ... 12).map { "\(String($0))월" })
    #expect((1 ... 12).map { CalendarText.monthShort($0, locale: Self.english) } == [
      "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec",
    ])
  }

  @Test("음력 칸 글자: 11.3 / 윤11.3 / L11.3")
  func lunarCellText() {
    let plain = LunarDate(year: 2026, month: 11, day: 3)
    let leap = LunarDate(year: 2026, month: 11, day: 3, isLeapMonth: true)
    #expect(CalendarText.lunarCellText(plain, locale: Self.korean) == "11.3")
    #expect(CalendarText.lunarCellText(plain, locale: Self.english) == "11.3")
    #expect(CalendarText.lunarCellText(leap, locale: Self.korean) == "윤11.3")
    #expect(CalendarText.lunarCellText(leap, locale: Self.english) == "L11.3")
  }

  @Test("날짜 칸 VoiceOver 라벨에 음력 구절 (날짜 다음·개수 앞)")
  func dayAccessibilityLabelWithLunar() {
    let day = CalendarSample.day(2026, 12, 25)
    let plain = LunarDate(year: 2026, month: 11, day: 7)
    let leap = LunarDate(year: 2025, month: 6, day: 1, isLeapMonth: true)
    #expect(CalendarText.dayAccessibilityLabel(day, entryCount: 2, isToday: true, lunar: plain, locale: Self.korean)
      == "오늘, 12월 25일 금요일, 음력 11월 7일, 디데이 2개")
    #expect(CalendarText.dayAccessibilityLabel(day, entryCount: 2, isToday: true, lunar: plain, locale: Self.english)
      == "Today, Friday, December 25, lunar 11/7, 2 D-Days")
    #expect(CalendarText.dayAccessibilityLabel(day, entryCount: 0, isToday: false, lunar: leap, locale: Self.korean)
      == "12월 25일 금요일, 음력 윤6월 1일")
    #expect(CalendarText.dayAccessibilityLabel(day, entryCount: 0, isToday: false, lunar: leap, locale: Self.english)
      == "Friday, December 25, lunar leap month 6, day 1")
  }
}
