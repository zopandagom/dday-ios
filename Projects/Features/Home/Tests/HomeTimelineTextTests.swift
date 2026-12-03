import Core
import Foundation
import Testing
@testable import HomeFeature

/// 기념일 문구: 상세 [기념일] 행(라벨·다음 기념일 요약·VoiceOver 값)과 기념일 목록 화면 행(종류·상대 표시·날짜·VoiceOver).
struct HomeTimelineTextTests {
  static let korean = Locale(identifier: "ko_KR")
  static let english = Locale(identifier: "en_US")

  func text(_ resource: LocalizedStringResource, _ locale: Locale) -> String {
    var resource = resource
    resource.locale = locale
    return String(localized: resource)
  }

  @Test("[기념일] 행 라벨·목록 화면 제목, 오늘 문구")
  func timelineTitles() {
    #expect(self.text(HomeText.timelineTitle, Self.korean) == "기념일")
    #expect(self.text(HomeText.timelineTitle, Self.english) == "Milestones")
    #expect(self.text(HomeText.timelineToday, Self.korean) == "오늘")
    #expect(self.text(HomeText.timelineToday, Self.english) == "Today")
  }

  @Test("기념일 목록 체크 칩·묶음 라벨·저장 실패 알림창 문구")
  func timelineFilterTexts() {
    #expect(self.text(HomeText.timelineFilterHundredDays, Self.korean) == "100일 단위")
    #expect(self.text(HomeText.timelineFilterHundredDays, Self.english) == "Every 100 Days")
    #expect(self.text(HomeText.timelineFilterAnniversaries, Self.korean) == "연 단위")
    #expect(self.text(HomeText.timelineFilterAnniversaries, Self.english) == "Yearly")
    #expect(self.text(HomeText.timelineFilterLabel, Self.korean) == "표시할 기념일")
    #expect(self.text(HomeText.timelineFilterLabel, Self.english) == "Milestones to show")
    #expect(self.text(HomeText.timelineFilterSaveFailedTitle, Self.korean) == "기념일 보기를 저장하지 못했어요")
    #expect(self.text(HomeText.timelineFilterSaveFailedTitle, Self.english) == "Couldn't Save Milestone Settings")
    #expect(self.text(HomeText.timelineFilterSaveFailedMessage, Self.korean) == "잠시 후 다시 시도해 주세요.")
    #expect(self.text(HomeText.timelineFilterSaveFailedMessage, Self.english) == "Please try again in a moment.")
  }

  @Test(
    "기념일 목록 종류 문구 (100일 단위는 1일째만 '째', 매년 반복 D-day 의 해마다 목표일도 N주년)",
    arguments: [
      (DDayCalendarMark.target, CountingStyle.dDay, "D-DAY", "D-DAY"),
      (.start, .dPlus, "시작일", "Start date"),
      (.milestone(.years(1)), .dPlus, "1주년", "1-year anniversary"),
      (.milestone(.years(126)), .dDay, "126주년", "126-year anniversary"),
      (.milestone(.hundredDays(100)), .dDay, "100일", "100 days"),
      (.milestone(.hundredDays(100)), .dPlus, "100일", "100 days"),
      (.milestone(.hundredDays(1000)), .dayOne, "1000일째", "Day 1000"),
    ]
  )
  func timelineKind(mark: DDayCalendarMark, style: CountingStyle, korean: String, english: String) {
    #expect(self.text(HomeText.timelineKind(mark, countingStyle: style), Self.korean) == korean)
    #expect(self.text(HomeText.timelineKind(mark, countingStyle: style), Self.english) == english)
  }

  @Test(
    "기념일 목록 상대 표시는 세는 방식과 무관하게 D-n·D+n·오늘",
    arguments: [
      (99, "D-99", "D-99"),
      (-3650, "D+3650", "D+3650"),
      (0, "오늘", "Today"),
    ]
  )
  func timelineRelative(days: Int, korean: String, english: String) {
    #expect(self.text(HomeText.timelineRelative(days), Self.korean) == korean)
    #expect(self.text(HomeText.timelineRelative(days), Self.english) == english)
  }

  @Test("기념일 목록 날짜는 카드와 같은 양력 + 짧은 요일")
  func timelineDate() {
    let day = HomeSample.day(2026, 12, 2)

    #expect(HomeText.timelineDate(day, locale: Self.korean) == "2026년 12월 2일(수)")
    #expect(HomeText.timelineDate(day, locale: Self.english) == "December 2, 2026 (Wed)")
    #expect(HomeText.timelineDate(day, locale: Self.korean) == HomeText.cardDateText(.solar(day), locale: Self.korean))
  }

  @Test("VoiceOver: 오늘만 있는 행은 오늘과 날짜")
  func timelineAccessibilityTodayOnly() {
    let row = DDayTimelineRow(day: HomeSample.day(2026, 12, 2), mark: nil, daysFromToday: 0)

    #expect(HomeText.timelineAccessibilityLabel(row, countingStyle: .dDay, locale: Self.korean)
      == "오늘, 2026년 12월 2일 수요일")
    #expect(HomeText.timelineAccessibilityLabel(row, countingStyle: .dDay, locale: Self.english)
      == "Today, Wednesday, December 2, 2026")
  }

  @Test("VoiceOver: 오늘이 기념일이면 오늘, 종류, 날짜")
  func timelineAccessibilityTodayMilestone() {
    let row = DDayTimelineRow(day: HomeSample.day(2026, 12, 2), mark: .milestone(.years(1)), daysFromToday: 0)

    #expect(HomeText.timelineAccessibilityLabel(row, countingStyle: .dPlus, locale: Self.korean)
      == "오늘, 1주년, 2026년 12월 2일 수요일")
    #expect(HomeText.timelineAccessibilityLabel(row, countingStyle: .dPlus, locale: Self.english)
      == "Today, 1-year anniversary, Wednesday, December 2, 2026")
  }

  @Test(
    "VoiceOver: 다가올·지난 행은 종류, 날짜, 남음·지남 (영어 단수·복수)",
    arguments: [
      (
        DDayTimelineRow(day: HomeSample.day(2027, 3, 11), mark: .milestone(.hundredDays(100)), daysFromToday: 99),
        "100일, 2027년 3월 11일 목요일, 99일 남음",
        "100 days, Thursday, March 11, 2027, 99 days left"
      ),
      (
        DDayTimelineRow(day: HomeSample.day(2026, 12, 3), mark: .target, daysFromToday: 1),
        "D-DAY, 2026년 12월 3일 목요일, 1일 남음",
        "D-DAY, Thursday, December 3, 2026, 1 day left"
      ),
      (
        DDayTimelineRow(day: HomeSample.day(2026, 12, 1), mark: .start, daysFromToday: -1),
        "시작일, 2026년 12월 1일 화요일, 1일 지남",
        "Start date, Tuesday, December 1, 2026, 1 day ago"
      ),
      (
        DDayTimelineRow(day: HomeSample.day(2026, 11, 20), mark: .target, daysFromToday: -12),
        "D-DAY, 2026년 11월 20일 금요일, 12일 지남",
        "D-DAY, Friday, November 20, 2026, 12 days ago"
      ),
    ]
  )
  func timelineAccessibilityOtherRows(row: DDayTimelineRow, korean: String, english: String) {
    #expect(HomeText.timelineAccessibilityLabel(row, countingStyle: .dDay, locale: Self.korean) == korean)
    #expect(HomeText.timelineAccessibilityLabel(row, countingStyle: .dDay, locale: Self.english) == english)
  }

  @Test(
    "[기념일] 행 요약: 오늘이 기념일이면 오늘, 아니면 다음 기념일과 D-n (매년 반복의 해마다 목표일은 N주년)",
    arguments: [
      (
        DDayTimelineRow(day: HomeSample.day(2026, 12, 27), mark: .milestone(.hundredDays(100)), daysFromToday: 25),
        CountingStyle.dDay,
        "다음 100일 · D-25",
        "Next: 100 days · D-25"
      ),
      (
        DDayTimelineRow(day: HomeSample.day(2026, 12, 27), mark: .target, daysFromToday: 25),
        CountingStyle.dDay,
        "다음 D-DAY · D-25",
        "Next: D-DAY · D-25"
      ),
      (
        DDayTimelineRow(day: HomeSample.day(2027, 1, 15), mark: .milestone(.years(127)), daysFromToday: 44),
        CountingStyle.dDay,
        "다음 127주년 · D-44",
        "Next: 127-year anniversary · D-44"
      ),
      (
        DDayTimelineRow(day: HomeSample.day(2026, 12, 2), mark: .milestone(.years(1)), daysFromToday: 0),
        CountingStyle.dPlus,
        "오늘 1주년",
        "Today: 1-year anniversary"
      ),
      (
        DDayTimelineRow(day: HomeSample.day(2026, 12, 5), mark: .milestone(.hundredDays(100)), daysFromToday: 3),
        CountingStyle.dayOne,
        "다음 100일째 · D-3",
        "Next: Day 100 · D-3"
      ),
    ]
  )
  func timelineSummary(row: DDayTimelineRow, style: CountingStyle, korean: String, english: String) {
    #expect(HomeText.timelineSummary(row, countingStyle: style, locale: Self.korean) == korean)
    #expect(HomeText.timelineSummary(row, countingStyle: style, locale: Self.english) == english)
  }

  @Test("[기념일] 행 요약: 대상이 없으면 nil (화살표만)")
  func timelineSummaryNone() {
    #expect(HomeText.timelineSummary(nil, countingStyle: .dDay, locale: Self.korean) == nil)
    #expect(HomeText.timelineSummaryAccessibilityValue(nil, countingStyle: .dDay, locale: Self.korean) == nil)
  }

  @Test("VoiceOver: [기념일] 행 값은 다음 기념일과 n일 남음, 오늘이면 화면 문구와 같다")
  func timelineSummaryAccessibilityValue() {
    let next = DDayTimelineRow(
      day: HomeSample.day(2026, 12, 27),
      mark: .milestone(.hundredDays(100)),
      daysFromToday: 25
    )
    #expect(HomeText.timelineSummaryAccessibilityValue(next, countingStyle: .dDay, locale: Self.korean)
      == "다음 100일, 25일 남음")
    let tomorrow = DDayTimelineRow(
      day: HomeSample.day(2026, 12, 3),
      mark: .milestone(.hundredDays(100)),
      daysFromToday: 1
    )
    #expect(HomeText.timelineSummaryAccessibilityValue(tomorrow, countingStyle: .dDay, locale: Self.english)
      == "Next: 100 days, 1 day left")
    let today = DDayTimelineRow(day: HomeSample.day(2026, 12, 2), mark: .milestone(.years(1)), daysFromToday: 0)
    #expect(HomeText.timelineSummaryAccessibilityValue(today, countingStyle: .dPlus, locale: Self.korean) == "오늘 1주년")
    #expect(HomeText.timelineSummaryAccessibilityValue(today, countingStyle: .dPlus, locale: Self.english)
      == "Today: 1-year anniversary")
  }
}
