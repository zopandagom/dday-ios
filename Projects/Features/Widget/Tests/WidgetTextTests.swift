import Core
import DDayStoreInterface
import Foundation
import Testing
@testable import WidgetFeature

/// 카탈로그 키 누락 검출과 Home·Calendar 와 같은 값인지 대표 문구를 문자열로 고정한다.
struct WidgetTextTests {
  let korean = WidgetSample.korean
  let english = WidgetSample.english

  func text(_ resource: LocalizedStringResource, _ locale: Locale) -> String {
    WidgetText.localized(resource, locale: locale)
  }

  @Test(
    "카운트 문구 (HomeText.count 와 같은 값)",
    arguments: [
      (DDayCountLabel.daysLeft(3), "D-3", "D-3"),
      (.dDay, "D-DAY", "D-DAY"),
      (.daysPassed(10), "D+10", "D+10"),
      (.dayNumber(12345), "12345일째", "Day 12345"),
      (.unavailable, "확인 필요", "Check Date"),
    ]
  )
  func count(label: DDayCountLabel, korean: String, english: String) {
    #expect(self.text(WidgetText.count(label), self.korean) == korean)
    #expect(self.text(WidgetText.count(label), self.english) == english)
  }

  @Test("다음 기념일: 다음 N일·오늘 N주년·1일째 방식·없음")
  func nextMilestone() {
    let next = DDayTimelineRow(
      day: WidgetSample.day(2026, 12, 29),
      mark: .milestone(.hundredDays(300)),
      daysFromToday: 25
    )
    #expect(WidgetText.nextMilestoneText(next, countingStyle: .dPlus, locale: self.korean) == "다음 300일 · D-25")
    #expect(WidgetText.nextMilestoneText(next, countingStyle: .dPlus, locale: self.english) == "Next: 300 days · D-25")
    #expect(WidgetText.nextMilestoneText(next, countingStyle: .dayOne, locale: self.korean) == "다음 300일째 · D-25")
    let today = DDayTimelineRow(day: WidgetSample.day(2026, 12, 4), mark: .milestone(.years(1)), daysFromToday: 0)
    #expect(WidgetText.nextMilestoneText(today, countingStyle: .dPlus, locale: self.korean) == "오늘 1주년")
    #expect(WidgetText
      .nextMilestoneText(today, countingStyle: .dPlus, locale: self.english) == "Today: 1-year anniversary")
    let target = DDayTimelineRow(day: WidgetSample.day(2026, 12, 9), mark: .target, daysFromToday: 5)
    #expect(WidgetText.nextMilestoneText(target, countingStyle: .dDay, locale: self.korean) == "다음 D-DAY · D-5")
    let start = DDayTimelineRow(day: WidgetSample.day(2026, 12, 9), mark: .start, daysFromToday: 5)
    #expect(WidgetText
      .nextMilestoneText(start, countingStyle: .dPlus, locale: self.english) == "Next: Start date · D-5")
    #expect(WidgetText.nextMilestoneText(nil, countingStyle: .dDay, locale: self.korean) == nil)
  }

  @Test("나이 (만 나이, 세는 나이 순서)")
  func age() {
    let age = DDayAge(countingAge: 45, fullAge: 44)
    #expect(WidgetText.ageText(age, locale: self.korean) == "45세 (만 44세)")
    #expect(WidgetText.ageText(age, locale: self.english) == "Age 44")
    #expect(WidgetText.ageText(nil, locale: self.korean) == nil)
  }

  @Test("날짜: 양력은 요일 포함, 음력은 음력 날짜, 계산 불가는 안내")
  func date() {
    let solar = DDayDate.solar(WidgetSample.day(2026, 12, 2))
    #expect(WidgetText.dateText(solar, locale: self.korean) == "2026년 12월 2일(수)")
    #expect(WidgetText.dateText(solar, locale: self.english) == "December 2, 2026 (Wed)")
    let lunar = DDayDate.lunar(LunarDate(year: 2026, month: 11, day: 3))
    #expect(WidgetText.dateText(lunar, locale: self.korean) == "음력 2026년 11월 3일")
    #expect(WidgetText.dateText(lunar, locale: self.english) == "Lunar 11/3/2026")
    let leap = DDayDate.lunar(LunarDate(year: 2025, month: 6, day: 1, isLeapMonth: true))
    #expect(WidgetText.dateText(leap, locale: self.korean) == "음력 2025년 윤6월 1일")
    #expect(WidgetText.dateText(nil, locale: self.korean) == "지원하지 않는 날짜예요")
    #expect(WidgetText.dateText(nil, locale: self.english) == "Unsupported date")
  }

  @Test("빈 상태·열 수 없음 두 이유 문구 (ko·en)")
  func messages() throws {
    let cases: [MessageCase] = [
      MessageCase(.noDDays, "디데이를 추가해 보세요", "앱에서 첫 디데이를 만들어요", "Add a D-Day", "Create your first D-Day in the app."),
      MessageCase(.emptyFolder, "이 폴더에 디데이가 없어요", nil, "No D-Days in This Folder", nil),
      MessageCase(.notChosen, "길게 눌러 디데이를 골라 주세요", nil, "Touch and hold to choose a D-Day.", nil),
      MessageCase(
        .missing,
        "디데이를 찾을 수 없어요",
        "길게 눌러 다른 디데이를 골라 주세요",
        "D-Day Not Found",
        "Touch and hold to choose another."
      ),
      MessageCase(.unavailable(.openApp), "디데이 앱을 열어 주세요", nil, "Open D-Day to see your D-Days.", nil),
      MessageCase(
        .unavailable(.migrationFailed),
        "위젯을 준비하지 못했어요",
        "저장 공간을 확인하고 앱을 다시 열어 주세요",
        "Couldn't Set Up the Widget",
        "Check your storage, then open D-Day again."
      ),
    ]
    for item in cases {
      let message = try #require(WidgetText.message(for: item.content))
      #expect(self.text(message.title, self.korean) == item.koTitle)
      #expect(self.text(message.title, self.english) == item.enTitle)
      #expect(message.message.map { self.text($0, self.korean) } == item.koMessage)
      #expect(message.message.map { self.text($0, self.english) } == item.enMessage)
    }
  }

  /// 내용 하나의 기대 문구 (ko·en 제목과 설명).
  private struct MessageCase {
    let content: DDayWidgetContent
    let koTitle: String
    let koMessage: String?
    let enTitle: String
    let enMessage: String?

    init(
      _ content: DDayWidgetContent,
      _ koTitle: String,
      _ koMessage: String?,
      _ enTitle: String,
      _ enMessage: String?
    ) {
      self.content = content
      self.koTitle = koTitle
      self.koMessage = koMessage
      self.enTitle = enTitle
      self.enMessage = enMessage
    }
  }

  @Test("앱 이름·샘플 제목·빈 값 표시")
  func fixed() {
    #expect(self.text(WidgetText.appName, self.korean) == "디데이")
    #expect(self.text(WidgetText.appName, self.english) == "D-Day")
    #expect(self.text(WidgetText.sampleTitle, self.korean) == "우리 1주년")
    #expect(self.text(WidgetText.sampleTitle, self.english) == "Our 1st Anniversary")
    #expect(self.text(WidgetText.noValue, self.korean) == "—")
  }

  @Test("인라인 한 줄과 접근성 라벨")
  func inlineAndAccessibility() throws {
    let today = WidgetSample.day(2026, 12, 2)
    let dDay = WidgetSample.dDay(1, WidgetSample.day(2026, 12, 5))
    let item = DDayWidgetItem(dDay: dDay, folders: [], today: today)
    #expect(WidgetText.inlineText(item, locale: self.korean) == "디데이 1 D-3")
    // 화면의 정보 줄(다음 기념일)도 읽는다
    let koNext = try #require(
      WidgetText.nextMilestoneText(item.nextMilestone, countingStyle: dDay.schedule.countingStyle, locale: self.korean)
    )
    let enNext = try #require(
      WidgetText.nextMilestoneText(item.nextMilestone, countingStyle: dDay.schedule.countingStyle, locale: self.english)
    )
    #expect(WidgetText.accessibilityLabel(item, locale: self.korean) == "디데이 1, D-3, 2026년 12월 5일(토), \(koNext)")
    #expect(
      WidgetText.accessibilityLabel(item, locale: self.english) == "디데이 1, D-3, December 5, 2026 (Sat), \(enNext)"
    )

    // 나이 표시를 켠 디데이는 나이도 끝에 읽는다
    let birthday = WidgetSample.dDay(2, WidgetSample.day(1990, 5, 5), repeatRule: .yearly, showsAge: true)
    let ageItem = DDayWidgetItem(dDay: birthday, folders: [], today: today)
    let age = try #require(WidgetText.ageText(ageItem.age, locale: self.korean))
    #expect(WidgetText.accessibilityLabel(ageItem, locale: self.korean).hasSuffix(", \(age)"))
  }

  @Test("달력: 달 제목·요일 머리 (CalendarText 와 같은 값)")
  func calendar() {
    #expect(WidgetText.monthTitle(WidgetSample.month(2026, 12), locale: self.korean) == "2026년 12월")
    #expect(WidgetText.monthTitle(WidgetSample.month(2026, 12), locale: self.english) == "December 2026")
    #expect(WidgetText.weekdays.map { self.text($0, self.korean) } == ["일", "월", "화", "수", "목", "금", "토"])
    #expect(WidgetText.weekdays.map { self.text($0, self.english) } == ["S", "M", "T", "W", "T", "F", "S"])
  }

  @Test("달력 머리줄 버튼 라벨: 이전 달·다음 달·이번 달로")
  func calendarTurnLabels() {
    #expect(self.text(WidgetText.previousMonth, self.korean) == "이전 달")
    #expect(self.text(WidgetText.previousMonth, self.english) == "Previous Month")
    #expect(self.text(WidgetText.nextMonth, self.korean) == "다음 달")
    #expect(self.text(WidgetText.nextMonth, self.english) == "Next Month")
    let month = WidgetSample.month(2027, 1)
    #expect(WidgetText.backToThisMonthLabel(month, locale: self.korean) == "2027년 1월, 이번 달로")
    #expect(WidgetText.backToThisMonthLabel(month, locale: self.english) == "January 2027, Back to This Month")
  }

  @Test("달력 칸 접근성 라벨: 오늘·개수")
  func calendarDayLabel() {
    let today = CalendarWidgetDay(
      day: WidgetSample.day(2026, 12, 25),
      isToday: true,
      dots: [.cloud, .mint],
      entryCount: 2
    )
    #expect(WidgetText.dayAccessibilityLabel(today, locale: self.korean) == "오늘, 12월 25일, 디데이 2개")
    #expect(WidgetText.dayAccessibilityLabel(today, locale: self.english) == "Today, December 25, 2 D-Days")
    let one = CalendarWidgetDay(day: WidgetSample.day(2026, 12, 3), isToday: false, dots: [.cloud], entryCount: 1)
    #expect(WidgetText.dayAccessibilityLabel(one, locale: self.english) == "December 3, 1 D-Day")
    let empty = CalendarWidgetDay(day: WidgetSample.day(2026, 12, 3), isToday: false, dots: [], entryCount: 0)
    #expect(WidgetText.dayAccessibilityLabel(empty, locale: self.korean) == "12월 3일")
  }
}
