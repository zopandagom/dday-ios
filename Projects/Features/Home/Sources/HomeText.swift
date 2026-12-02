import Core
import Foundation

/// 홈 화면 문구. 모두 이 모듈의 `Localizable.xcstrings`(ko·en)에서 온다.
/// 키는 `home.` 으로 시작하는 문자열 리터럴로 쓰고, 값은 `\(String(…))` 로만 넣는다 (카탈로그 키의 `%@`).
/// 숫자를 문자열로 넘기는 것은 Int 보간(`%lld`)이 로캘 자릿수 구분("2,027년", "Day 12,345")을 붙이기 때문이다.
enum HomeText {
  static var title: LocalizedStringResource { self.resource("home.title") }
  static var add: LocalizedStringResource { self.resource("home.add") }
  static var loading: LocalizedStringResource { self.resource("home.loading") }
  static var emptyTitle: LocalizedStringResource { self.resource("home.empty.title") }
  static var emptyMessage: LocalizedStringResource { self.resource("home.empty.message") }
  static var loadFailedTitle: LocalizedStringResource { self.resource("home.loadFailed.title") }
  static var loadFailedMessage: LocalizedStringResource { self.resource("home.loadFailed.message") }
  static var retry: LocalizedStringResource { self.resource("home.retry") }
  static var delete: LocalizedStringResource { self.resource("home.delete") }
  static var deleteFailedTitle: LocalizedStringResource { self.resource("home.deleteFailed.title") }
  static var deleteFailedMessage: LocalizedStringResource { self.resource("home.deleteFailed.message") }
  static var confirm: LocalizedStringResource { self.resource("home.confirm") }
  static var dateUnavailable: LocalizedStringResource { self.resource("home.date.unavailable") }
  static var detailEdit: LocalizedStringResource { self.resource("home.detail.edit") }
  static var detailDate: LocalizedStringResource { self.resource("home.detail.date") }
  static var detailFirstDate: LocalizedStringResource { self.resource("home.detail.firstDate") }
  static var detailRepeat: LocalizedStringResource { self.resource("home.detail.repeat") }
  static var detailCounting: LocalizedStringResource { self.resource("home.detail.counting") }
  static var detailFolder: LocalizedStringResource { self.resource("home.detail.folder") }
  static var filterAll: LocalizedStringResource { self.resource("home.filter.all") }
  static var folderManager: LocalizedStringResource { self.resource("home.folderManager") }
  static var calendar: LocalizedStringResource { self.resource("home.calendar") }
  static var filterEmptyFolderTitle: LocalizedStringResource { self.resource("home.filterEmpty.folderTitle") }
  static var filterEmptyUnfiledTitle: LocalizedStringResource { self.resource("home.filterEmpty.unfiledTitle") }
  static var filterEmptyFolderMessage: LocalizedStringResource { self.resource("home.filterEmpty.folderMessage") }
  static var filterEmptyUnfiledMessage: LocalizedStringResource { self.resource("home.filterEmpty.unfiledMessage") }
  static var info: LocalizedStringResource { self.resource("home.info") }
  static var infoClose: LocalizedStringResource { self.resource("home.info.close") }
  static var infoPromises: LocalizedStringResource { self.resource("home.info.promises") }
  static var infoPromiseFree: LocalizedStringResource { self.resource("home.info.promise.free") }
  static var infoPromiseOnDevice: LocalizedStringResource { self.resource("home.info.promise.onDevice") }
  static var infoPromiseNoServer: LocalizedStringResource { self.resource("home.info.promise.noServer") }
  static var infoLicenses: LocalizedStringResource { self.resource("home.info.licenses") }
  static var infoLicensesFooter: LocalizedStringResource { self.resource("home.info.licenses.footer") }

  /// 카드의 카운트 문구 ("D-3", "D-DAY", "D+10", "11일째").
  static func count(_ label: DDayCountLabel) -> LocalizedStringResource {
    switch label {
    case let .daysLeft(days):
      self.resource("home.count.daysLeft \(String(days))")
    case .dDay:
      self.resource("home.count.dDay")
    case let .daysPassed(days):
      self.resource("home.count.daysPassed \(String(days))")
    case let .dayNumber(number):
      self.resource("home.count.dayNumber \(String(number))")
    case .unavailable:
      self.resource("home.count.unavailable")
    }
  }

  /// 상세의 날짜 문구 (카드의 음력·계산 불가에도 쓴다). 양력은 `locale` 의 긴 날짜 형식(요일 없음),
  /// 음력은 카탈로그 문구, 계산 불가는 안내 문구. 카드의 양력(요일 포함)은 `cardDateText`.
  static func dateText(_ date: DDayDate?, locale: Locale) -> String {
    switch date {
    case let .solar(day):
      self.solarText(day, locale: locale)
    case let .lunar(lunar):
      self.localized(
        lunar.isLeapMonth
          ? self.resource("home.date.lunarLeap \(String(lunar.year)) \(String(lunar.month)) \(String(lunar.day))")
          : self.resource("home.date.lunar \(String(lunar.year)) \(String(lunar.month)) \(String(lunar.day))"),
        locale: locale
      )
    case nil:
      self.localized(self.dateUnavailable, locale: locale)
    }
  }

  /// 목록 카드의 날짜 문구. 양력은 요일을 붙이고("2026년 12월 2일(수)"), 음력·계산 불가는 `dateText` 와 같다.
  static func cardDateText(_ date: DDayDate?, locale: Locale) -> String {
    guard case let .solar(day) = date else { return self.dateText(date, locale: locale) }
    return self.solarTextWithWeekday(day, locale: locale)
  }

  /// 목록 카드에서 음력 날짜 아래에 붙이는 양력 줄 ("(양력 2026년 12월 2일(수))"). 양력이거나 변환할 수 없으면 nil.
  static func cardSolarDate(_ date: DDayDate?, locale: Locale) -> String? {
    guard case let .lunar(lunar) = date, let day = KoreanLunarCalendar.solarDay(from: lunar) else { return nil }
    return self.localized(
      self.resource("home.card.solarDate \(self.solarTextWithWeekday(day, locale: locale))"),
      locale: locale
    )
  }

  /// 목록 카드·상세 헤더의 나이 줄 ("45세 (만 44세)", 영어는 세는 나이 개념이 없어 만 나이만 "Age 44"). 나이가 없으면 nil.
  /// 인자는 (만 나이, 세는 나이) 순서: 영어 값이 마지막 인자만 쓰지 않게 한다.
  static func ageText(_ age: DDayAge?, locale: Locale) -> String? {
    guard let age else { return nil }
    return self.localized(
      self.resource("home.card.age \(String(age.fullAge)) \(String(age.countingAge))"),
      locale: locale
    )
  }

  /// 목록 카드에서 D+·1일째 카운트 아래에 붙이는 지난 기간 ("(1년 2개월 3일)").
  /// 0 인 년·개월·일은 빼고(아직 1년·1개월이 안 지났으면 년·개월 없음), 모두 0 이면 nil.
  static func elapsedText(_ period: ElapsedPeriod?, locale: Locale) -> String? {
    guard let period else { return nil }
    let parts: [LocalizedStringResource] = [
      period.years == 0 ? nil
        : period.years == 1 ? self.resource("home.elapsed.year \(String(period.years))")
        : self.resource("home.elapsed.years \(String(period.years))"),
      period.months == 0 ? nil
        : period.months == 1 ? self.resource("home.elapsed.month \(String(period.months))")
        : self.resource("home.elapsed.months \(String(period.months))"),
      period.days == 0 ? nil
        : period.days == 1 ? self.resource("home.elapsed.day \(String(period.days))")
        : self.resource("home.elapsed.days \(String(period.days))"),
    ].compactMap(\.self)
    guard !parts.isEmpty else { return nil }
    let joined = parts.map { self.localized($0, locale: locale) }.joined(separator: " ")
    return self.localized(self.resource("home.elapsed \(joined)"), locale: locale)
  }

  /// 상세의 반복 문구 (편집 화면의 `editor.repeat.*` 와 같은 값).
  static func repeatText(_ rule: RepeatRule) -> LocalizedStringResource {
    switch rule {
    case .none: self.resource("home.detail.repeat.none")
    case .yearly: self.resource("home.detail.repeat.yearly")
    }
  }

  /// 상세의 세는 방식 문구 (편집 화면의 `editor.counting.*` 와 같은 값).
  static func countingText(_ style: CountingStyle) -> LocalizedStringResource {
    switch style {
    case .dDay: self.resource("home.detail.counting.dDay")
    case .dPlus: self.resource("home.detail.counting.dPlus")
    case .dayOne: self.resource("home.detail.counting.dayOne")
    }
  }

  /// 상세에서 음력 날짜 아래에 붙이는 양력 줄 ("양력 2027년 2월 7일"). 양력 형식은 `dateText` 의 양력과 같다.
  static func detailSolarDate(_ day: CalendarDay, locale: Locale) -> String {
    self.localized(self.resource("home.detail.solarDate \(self.solarText(day, locale: locale))"), locale: locale)
  }

  /// 그 날의 GMT 자정을 GMT 로 형식화한다. 변환과 형식화가 같은 고정 시간대라 기기 시간대와 무관하게 하루 밀리지 않는다.
  private static func solarText(_ day: CalendarDay, locale: Locale) -> String {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = .gmt
    guard let date = calendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day)) else {
      return self.localized(self.dateUnavailable, locale: locale)
    }
    return date.formatted(Date.FormatStyle(
      date: .long,
      time: .omitted,
      locale: locale,
      calendar: calendar,
      timeZone: .gmt
    ))
  }

  /// 양력 날짜와 짧은 요일 ("2026년 12월 2일(수)", "December 2, 2026 (Wed)"). 요일도 GMT 로 구해 날짜와 어긋나지 않는다.
  private static func solarTextWithWeekday(_ day: CalendarDay, locale: Locale) -> String {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = .gmt
    guard let date = calendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day)) else {
      return self.localized(self.dateUnavailable, locale: locale)
    }
    let weekday = date.formatted(
      Date.FormatStyle(locale: locale, calendar: calendar, timeZone: .gmt).weekday(.abbreviated)
    )
    return self.localized(
      self.resource("home.card.dateWithWeekday \(self.solarText(day, locale: locale)) \(weekday)"),
      locale: locale
    )
  }

  private static func localized(_ resource: LocalizedStringResource, locale: Locale) -> String {
    var resource = resource
    resource.locale = locale
    return String(localized: resource)
  }

  private static func resource(_ key: String.LocalizationValue) -> LocalizedStringResource {
    LocalizedStringResource(key, bundle: .atURL(Bundle.module.bundleURL))
  }
}
