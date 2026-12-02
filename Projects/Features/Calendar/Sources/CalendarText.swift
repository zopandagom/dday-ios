import Core
import Foundation

/// 달력 화면 문구. 모두 이 모듈의 `Localizable.xcstrings`(ko·en)에서 온다.
/// 키는 `calendar.` 으로 시작하는 문자열 리터럴로 쓰고, 값은 `\(String(…))` 로만 넣는다 (카탈로그 키의 `%@`).
/// 숫자를 문자열로 넘기는 것은 Int 보간(`%lld`)이 로캘 자릿수 구분("2,026")을 붙이기 때문이다.
/// 달 제목·날짜 머리·접근성 라벨은 Foundation 날짜 형식 대신 연·월·일 숫자와 JDN 요일(`CalendarMonthGrid.weekdayIndex`),
/// 카탈로그의 달 이름·요일 이름으로 만든다: Foundation 그레고리력은 1582년 10월 이전을 율리우스력으로 바꿔
/// `CalendarDay`(앞으로 늘린 그레고리력)와 날짜·요일이 어긋나기 때문이다.
enum CalendarText {
  static var title: LocalizedStringResource { self.resource("calendar.title") }
  static var today: LocalizedStringResource { self.resource("calendar.today") }
  static var previousMonth: LocalizedStringResource { self.resource("calendar.previousMonth") }
  static var nextMonth: LocalizedStringResource { self.resource("calendar.nextMonth") }
  static var emptyTitle: LocalizedStringResource { self.resource("calendar.empty.title") }
  static var emptyMessage: LocalizedStringResource { self.resource("calendar.empty.message") }

  /// 요일 머리 7개 (일요일부터, "일"·"S").
  static var weekdays: [LocalizedStringResource] {
    [
      self.resource("calendar.weekday.sun"), self.resource("calendar.weekday.mon"),
      self.resource("calendar.weekday.tue"), self.resource("calendar.weekday.wed"),
      self.resource("calendar.weekday.thu"), self.resource("calendar.weekday.fri"),
      self.resource("calendar.weekday.sat"),
    ]
  }

  /// 달 제목 ("2026년 12월", "December 2026").
  static func monthTitle(_ month: CalendarMonth, locale: Locale) -> String {
    self.localized(
      self.resource("calendar.monthTitle \(String(month.year)) \(self.monthName(month.month, locale: locale))"),
      locale: locale
    )
  }

  /// 고른 날 머리 ("12월 25일 (금)", "Fri, December 25").
  static func dayHeader(_ day: CalendarDay, locale: Locale) -> String {
    let month = self.monthName(day.month, locale: locale)
    let weekday = self.weekdayName(of: day, short: true, locale: locale)
    return self.localized(
      self.resource("calendar.dayHeader \(month) \(String(day.day)) \(weekday)"),
      locale: locale
    )
  }

  /// 항목 종류 문구 ("D-day", "시작일", "1주년", "D+100", "100일째").
  static func kind(_ kind: CalendarEntryKind) -> LocalizedStringResource {
    switch kind {
    case .target: self.resource("calendar.kind.target")
    case .start: self.resource("calendar.kind.start")
    case let .anniversary(years): self.resource("calendar.kind.anniversary \(String(years))")
    case let .daysSince(number): self.resource("calendar.kind.daysSince \(String(number))")
    case let .dayCount(number): self.resource("calendar.kind.dayCount \(String(number))")
    }
  }

  /// 날짜 칸의 VoiceOver 라벨 ("오늘, 12월 25일 금요일, 디데이 2개", "Today, Friday, December 25, 2 D-days").
  /// 오늘이 아니면 "오늘" 없음, 항목이 없으면 개수 없음.
  static func dayAccessibilityLabel(_ day: CalendarDay, entryCount: Int, isToday: Bool, locale: Locale) -> String {
    let month = self.monthName(day.month, locale: locale)
    let weekday = self.weekdayName(of: day, short: false, locale: locale)
    let date = self.localized(
      self.resource("calendar.dayLabel \(month) \(String(day.day)) \(weekday)"),
      locale: locale
    )
    let counted = switch entryCount {
    case ...0: date
    case 1: self.localized(self.resource("calendar.dayLabel.count.one \(date) \(String(entryCount))"), locale: locale)
    default: self.localized(
        self.resource("calendar.dayLabel.count.other \(date) \(String(entryCount))"),
        locale: locale
      )
    }
    guard isToday else { return counted }
    return self.localized(self.resource("calendar.dayLabel.today \(counted)"), locale: locale)
  }

  /// 달 이름 ("12월", "December").
  private static func monthName(_ month: Int, locale: Locale) -> String {
    let names: [LocalizedStringResource] = [
      self.resource("calendar.month.1"), self.resource("calendar.month.2"), self.resource("calendar.month.3"),
      self.resource("calendar.month.4"), self.resource("calendar.month.5"), self.resource("calendar.month.6"),
      self.resource("calendar.month.7"), self.resource("calendar.month.8"), self.resource("calendar.month.9"),
      self.resource("calendar.month.10"), self.resource("calendar.month.11"), self.resource("calendar.month.12"),
    ]
    // `CalendarMonth`·`CalendarDay` 의 월은 늘 1~12 다.
    let resource = names[min(max(month, 1), 12) - 1]
    return self.localized(resource, locale: locale)
  }

  /// 요일 이름. `short` 면 "금"·"Fri", 아니면 "금요일"·"Friday".
  private static func weekdayName(of day: CalendarDay, short: Bool, locale: Locale) -> String {
    let names: [LocalizedStringResource] = short
      ? [
        self.resource("calendar.weekdayShort.sun"), self.resource("calendar.weekdayShort.mon"),
        self.resource("calendar.weekdayShort.tue"), self.resource("calendar.weekdayShort.wed"),
        self.resource("calendar.weekdayShort.thu"), self.resource("calendar.weekdayShort.fri"),
        self.resource("calendar.weekdayShort.sat"),
      ]
      : [
        self.resource("calendar.weekdayFull.sun"), self.resource("calendar.weekdayFull.mon"),
        self.resource("calendar.weekdayFull.tue"), self.resource("calendar.weekdayFull.wed"),
        self.resource("calendar.weekdayFull.thu"), self.resource("calendar.weekdayFull.fri"),
        self.resource("calendar.weekdayFull.sat"),
      ]
    return self.localized(names[CalendarMonthGrid.weekdayIndex(of: day)], locale: locale)
  }

  static func localized(_ resource: LocalizedStringResource, locale: Locale) -> String {
    var resource = resource
    resource.locale = locale
    return String(localized: resource)
  }

  private static func resource(_ key: String.LocalizationValue) -> LocalizedStringResource {
    LocalizedStringResource(key, bundle: .atURL(Bundle.module.bundleURL))
  }
}
