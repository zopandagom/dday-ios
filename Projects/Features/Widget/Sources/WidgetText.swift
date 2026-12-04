import Core
import Foundation

/// 위젯 문구. 모두 이 모듈의 `Localizable.xcstrings`(ko·en)에서 온다. 키는 `widget.` 으로 시작하는 문자열 리터럴로 쓰고,
/// 값은 `\(String(…))` 로만 넣는다 (카탈로그 키의 `%@`, 숫자 자릿수 구분 없음).
/// 카운트·날짜·나이·다음 기념일은 Home 의 `HomeText.count`·`cardDateText`(음력은 음력 날짜만)·`ageText`·`timelineSummary`,
/// 달력 요일·달 이름은 Calendar 의 `CalendarText` 와 **같은 뜻·같은 ko/en 문구를 복제**한다 (Feature 끼리 import 하지 않는다).
/// 날짜는 Foundation 형식 대신 GMT 로 고정한 형식(양력)·카탈로그 문구(음력·달력)라 기기 시간대와 무관하다.
enum WidgetText {
  // MARK: - 빈 상태·실패

  static var noDDaysTitle: LocalizedStringResource { self.resource("widget.empty.noDDays.title") }
  static var noDDaysMessage: LocalizedStringResource { self.resource("widget.empty.noDDays.message") }
  static var emptyFolder: LocalizedStringResource { self.resource("widget.empty.emptyFolder") }
  static var notChosen: LocalizedStringResource { self.resource("widget.empty.notChosen") }
  static var missingTitle: LocalizedStringResource { self.resource("widget.empty.missing.title") }
  static var missingMessage: LocalizedStringResource { self.resource("widget.empty.missing.message") }
  static var openApp: LocalizedStringResource { self.resource("widget.unavailable.openApp") }
  static var migrationFailedTitle: LocalizedStringResource {
    self.resource("widget.unavailable.migrationFailed.title")
  }

  static var migrationFailedMessage: LocalizedStringResource {
    self.resource("widget.unavailable.migrationFailed.message")
  }

  /// 갤러리 샘플 디데이 제목.
  static var sampleTitle: LocalizedStringResource { self.resource("widget.sample.title") }
  /// 인라인 잠금 화면의 빈 상태 (앱 이름).
  static var appName: LocalizedStringResource { self.resource("widget.appName") }
  /// 원형 잠금 화면의 빈 상태 표시.
  static var noValue: LocalizedStringResource { self.resource("widget.noValue") }

  /// 빈 상태·실패의 제목과 안내 (안내가 없으면 nil). `.dDay` 는 부르지 않는다 (nil, nil 이 아니라 제목 없음).
  static func message(for content: DDayWidgetContent)
    -> (title: LocalizedStringResource, message: LocalizedStringResource?)?
  {
    switch content {
    case .dDay: nil
    case .noDDays: (self.noDDaysTitle, self.noDDaysMessage)
    case .emptyFolder: (self.emptyFolder, nil)
    case .notChosen: (self.notChosen, nil)
    case .missing: (self.missingTitle, self.missingMessage)
    case let .unavailable(reason): self.message(for: reason)
    }
  }

  static func message(
    for reason: DDayWidgetContent.UnavailableReason
  ) -> (title: LocalizedStringResource, message: LocalizedStringResource?) {
    switch reason {
    case .openApp: (self.openApp, nil)
    case .migrationFailed: (self.migrationFailedTitle, self.migrationFailedMessage)
    }
  }

  // MARK: - 디데이

  /// 카운트 문구 ("D-3", "D-DAY", "D+10", "11일째", "확인 필요"). `HomeText.count` 와 같은 값.
  static func count(_ label: DDayCountLabel) -> LocalizedStringResource {
    switch label {
    case let .daysLeft(days): self.resource("widget.count.daysLeft \(String(days))")
    case .dDay: self.resource("widget.count.dDay")
    case let .daysPassed(days): self.resource("widget.count.daysPassed \(String(days))")
    case let .dayNumber(number): self.resource("widget.count.dayNumber \(String(number))")
    case .unavailable: self.resource("widget.count.unavailable")
    }
  }

  /// 날짜 줄. 양력은 요일을 붙이고("2026년 12월 2일(수)"), 음력은 음력 날짜("음력 2026년 11월 3일"), 계산 불가는 안내 문구.
  /// `HomeText.cardDateText` 와 같은 값 (위젯은 음력 아래 양력 줄을 두지 않는다).
  static func dateText(_ date: DDayDate?, locale: Locale) -> String {
    switch date {
    case let .solar(day):
      guard let solar = self.solarText(day, locale: locale), let weekday = self.weekdayText(day, locale: locale) else {
        return self.localized(self.resource("widget.date.unavailable"), locale: locale)
      }
      return self.localized(self.resource("widget.date.withWeekday \(solar) \(weekday)"), locale: locale)
    case let .lunar(lunar):
      let year = String(lunar.year)
      let month = String(lunar.month)
      let day = String(lunar.day)
      return self.localized(
        lunar.isLeapMonth
          ? self.resource("widget.date.lunarLeap \(year) \(month) \(day)")
          : self.resource("widget.date.lunar \(year) \(month) \(day)"),
        locale: locale
      )
    case nil:
      return self.localized(self.resource("widget.date.unavailable"), locale: locale)
    }
  }

  /// 나이 줄 ("45세 (만 44세)", 영어 "Age 44"). `HomeText.ageText` 와 같은 값. 나이가 없으면 nil.
  static func ageText(_ age: DDayAge?, locale: Locale) -> String? {
    guard let age else { return nil }
    return self.localized(
      self.resource("widget.age \(String(age.fullAge)) \(String(age.countingAge))"),
      locale: locale
    )
  }

  /// 다음 기념일 줄 ("다음 300일 · D-25", 오늘이면 "오늘 1주년"). `HomeText.timelineSummary` 와 같은 값. 없으면 nil.
  static func nextMilestoneText(_ row: DDayTimelineRow?, countingStyle: CountingStyle, locale: Locale) -> String? {
    guard let row, let mark = row.mark else { return nil }
    let kind = self.localized(self.milestoneKind(mark, countingStyle: countingStyle), locale: locale)
    if row.isToday {
      return self.localized(self.resource("widget.timeline.summary.today \(kind)"), locale: locale)
    }
    let relative = self.localized(
      row.daysFromToday > 0 ? self.count(.daysLeft(row.daysFromToday)) : self.count(.daysPassed(-row.daysFromToday)),
      locale: locale
    )
    return self.localized(self.resource("widget.timeline.summary.next \(kind) \(relative)"), locale: locale)
  }

  /// 인라인 잠금 화면 한 줄 ("우리 1주년 D-3").
  static func inlineText(_ item: DDayWidgetItem, locale: Locale) -> String {
    let count = self.localized(self.count(item.status.label), locale: locale)
    return self.localized(self.resource("widget.inline \(item.dDay.title) \(count)"), locale: locale)
  }

  /// 위젯 전체를 VoiceOver 가 한 번에 읽는 라벨 ("우리 1주년, D-3, 2026년 12월 5일(토)") 뒤에 작게·중간의 정보 줄
  /// (`DDayWidgetDetailLines`)과 같은 다음 기념일·나이(있을 때만)를 ", " 로 잇는다. 잠금 화면 원형·직사각형도 같은 라벨이라
  /// 화면에 없는 다음 기념일·나이까지 읽는다.
  static func accessibilityLabel(_ item: DDayWidgetItem, locale: Locale) -> String {
    let count = self.localized(self.count(item.status.label), locale: locale)
    let date = self.dateText(item.status.date, locale: locale)
    let base = self.localized(self.resource("widget.accessibility \(item.dDay.title) \(count) \(date)"), locale: locale)
    let next = self.nextMilestoneText(
      item.nextMilestone,
      countingStyle: item.dDay.schedule.countingStyle,
      locale: locale
    )
    return ([base] + [next, self.ageText(item.age, locale: locale)].compactMap(\.self)).joined(separator: ", ")
  }

  // MARK: - 달력

  /// 요일 머리 7개 (일요일부터, "일"·"S").
  static var weekdays: [LocalizedStringResource] {
    [
      self.resource("widget.calendar.weekday.sun"), self.resource("widget.calendar.weekday.mon"),
      self.resource("widget.calendar.weekday.tue"), self.resource("widget.calendar.weekday.wed"),
      self.resource("widget.calendar.weekday.thu"), self.resource("widget.calendar.weekday.fri"),
      self.resource("widget.calendar.weekday.sat"),
    ]
  }

  /// 달 제목 ("2026년 12월", "December 2026"). `CalendarText.monthTitle` 과 같은 값.
  static func monthTitle(_ month: CalendarMonth, locale: Locale) -> String {
    self.localized(
      self.resource("widget.calendar.monthTitle \(String(month.year)) \(self.monthName(month.month, locale: locale))"),
      locale: locale
    )
  }

  /// 날짜 칸의 VoiceOver 라벨 ("오늘, 12월 25일, 디데이 2개", "Today, December 25, 2 D-Days"). 오늘이 아니면 "오늘" 없음,
  /// 항목이 없으면 개수 없음.
  static func dayAccessibilityLabel(_ day: CalendarWidgetDay, locale: Locale) -> String {
    let date = self.localized(
      self.resource("widget.calendar.dayLabel \(self.monthName(day.day.month, locale: locale)) \(String(day.day.day))"),
      locale: locale
    )
    let counted = switch day.entryCount {
    case ...0: date
    case 1: self.localized(
        self.resource("widget.calendar.dayLabel.count.one \(date) \(String(day.entryCount))"),
        locale: locale
      )
    default: self.localized(
        self.resource("widget.calendar.dayLabel.count.other \(date) \(String(day.entryCount))"),
        locale: locale
      )
    }
    guard day.isToday else { return counted }
    return self.localized(self.resource("widget.calendar.dayLabel.today \(counted)"), locale: locale)
  }

  // MARK: - 내부

  /// 기념일 종류 ("D-DAY", "시작일", "1주년", "100일", 1일째 방식이면 "100일째"). `HomeText.timelineKind` 와 같은 값.
  private static func milestoneKind(_ mark: DDayCalendarMark, countingStyle: CountingStyle) -> LocalizedStringResource {
    switch mark {
    case .target:
      self.resource("widget.timeline.kind.target")
    case .start:
      self.resource("widget.timeline.kind.start")
    case let .milestone(.years(years)):
      self.resource("widget.timeline.kind.anniversary \(String(years))")
    case let .milestone(.hundredDays(days)):
      if countingStyle == .dayOne {
        self.resource("widget.timeline.kind.dayCount \(String(days))")
      } else {
        self.resource("widget.timeline.kind.days \(String(days))")
      }
    }
  }

  /// 달 이름 ("12월", "December"). `CalendarMonth`·`CalendarDay` 의 월은 늘 1~12 다.
  private static func monthName(_ month: Int, locale: Locale) -> String {
    let names: [LocalizedStringResource] = [
      self.resource("widget.calendar.month.1"), self.resource("widget.calendar.month.2"),
      self.resource("widget.calendar.month.3"), self.resource("widget.calendar.month.4"),
      self.resource("widget.calendar.month.5"), self.resource("widget.calendar.month.6"),
      self.resource("widget.calendar.month.7"), self.resource("widget.calendar.month.8"),
      self.resource("widget.calendar.month.9"), self.resource("widget.calendar.month.10"),
      self.resource("widget.calendar.month.11"), self.resource("widget.calendar.month.12"),
    ]
    return self.localized(names[min(max(month, 1), 12) - 1], locale: locale)
  }

  /// 그 날의 GMT 자정을 GMT 로 형식화한 긴 날짜 ("2026년 12월 2일", "December 2, 2026"). 만들 수 없으면 nil.
  private static func solarText(_ day: CalendarDay, locale: Locale) -> String? {
    self.gmtDate(day).map { date in
      date.formatted(Date.FormatStyle(
        date: .long,
        time: .omitted,
        locale: locale,
        calendar: self.gmtCalendar,
        timeZone: .gmt
      ))
    }
  }

  /// 짧은 요일 ("수", "Wed"). 날짜와 같은 GMT 로 구한다.
  private static func weekdayText(_ day: CalendarDay, locale: Locale) -> String? {
    self.gmtDate(day).map { date in
      date.formatted(Date.FormatStyle(locale: locale, calendar: self.gmtCalendar, timeZone: .gmt).weekday(.abbreviated))
    }
  }

  private static var gmtCalendar: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = .gmt
    return calendar
  }

  private static func gmtDate(_ day: CalendarDay) -> Date? {
    self.gmtCalendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day))
  }

  static func localized(_ resource: LocalizedStringResource, locale: Locale) -> String {
    var resource = resource
    resource.locale = locale
    return String(localized: resource)
  }

  static func resource(_ key: String.LocalizationValue) -> LocalizedStringResource {
    LocalizedStringResource(key, bundle: .atURL(Bundle.module.bundleURL))
  }
}
