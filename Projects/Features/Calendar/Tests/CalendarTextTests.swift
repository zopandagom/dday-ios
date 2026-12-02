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
      (CalendarEntryKind.target, "D-day", "D-day"),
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
      (1, false, "12월 25일 금요일, 디데이 1개", "Friday, December 25, 1 D-day"),
      (2, true, "오늘, 12월 25일 금요일, 디데이 2개", "Today, Friday, December 25, 2 D-days"),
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
      (CalendarText.emptyTitle, "이 날은 디데이가 없어요", "Nothing on this day"),
      (CalendarText.emptyMessage, "다른 날을 골라 보세요", "Pick another day"),
    ]
  )
  func screenTexts(resource: LocalizedStringResource, korean: String, english: String) {
    #expect(self.text(resource, Self.korean) == korean)
    #expect(self.text(resource, Self.english) == english)
  }
}
