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
  /// 상세 툴바 [공유] 의 접근성 라벨 (아이콘만 보인다).
  static var detailShare: LocalizedStringResource { self.resource("home.detail.share") }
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
  static var timelineTitle: LocalizedStringResource { self.resource("home.timeline.title") }
  static var timelineToday: LocalizedStringResource { self.resource("home.timeline.today") }
  /// 기념일 목록 화면 위 체크 칩 (편집 화면 알림 범주 "100일 단위 알림"·"연 단위 알림"과 맞춘다).
  static var timelineFilterHundredDays: LocalizedStringResource { self.resource("home.timeline.filter.hundredDays") }
  static var timelineFilterAnniversaries: LocalizedStringResource {
    self.resource("home.timeline.filter.anniversaries")
  }

  /// 체크 칩 묶음의 VoiceOver 라벨.
  static var timelineFilterLabel: LocalizedStringResource { self.resource("home.timeline.filter.label") }
  static var timelineFilterSaveFailedTitle: LocalizedStringResource {
    self.resource("home.timeline.filterSaveFailed.title")
  }

  static var timelineFilterSaveFailedMessage: LocalizedStringResource {
    self.resource("home.timeline.filterSaveFailed.message")
  }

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

  /// 상세의 세는 방식 문구 (편집 화면 Picker 의 `editor.counting.*` 와 같은 값). 당일을 1일로 세면 뒤에 붙인다:
  /// D-day 당일 포함(`DDaySchedule.includesStartDay`)은 "· 당일을 1일로", `.dayOne` 은 "지난 날 (D+) · 시작일을 1일로".
  static func countingText(_ style: CountingStyle, includesStartDay: Bool = false) -> LocalizedStringResource {
    switch style {
    case .dDay where includesStartDay: self.resource("home.detail.counting.dDay.includesStartDay")
    case .dDay: self.resource("home.detail.counting.dDay")
    case .dPlus: self.resource("home.detail.counting.dPlus")
    case .dayOne: self.resource("home.detail.counting.dayOne")
    }
  }

  /// 상세에서 음력 날짜 아래에 붙이는 양력 줄 ("양력 2027년 2월 7일"). 양력 형식은 `dateText` 의 양력과 같다.
  static func detailSolarDate(_ day: CalendarDay, locale: Locale) -> String {
    self.localized(self.resource("home.detail.solarDate \(self.solarText(day, locale: locale))"), locale: locale)
  }

  /// 기념일 목록 행의 종류 문구. 디데이 날짜는 "D-DAY"(D-day 방식)·"시작일"(D+·1일째), N주년은 "1주년",
  /// 100일 단위는 D-day·D+ 면 "100일", 1일째면 화면 숫자 기준이라 "100일째" (오른쪽 D-n/D+n 과 겹치지 않게 D± 를 쓰지 않는다).
  static func timelineKind(_ mark: DDayCalendarMark, countingStyle: CountingStyle) -> LocalizedStringResource {
    switch mark {
    case .target:
      self.resource("home.timeline.kind.target")
    case .start:
      self.resource("home.timeline.kind.start")
    case let .milestone(.years(years)):
      self.resource("home.timeline.kind.anniversary \(String(years))")
    case let .milestone(.hundredDays(days)):
      if countingStyle == .dayOne {
        self.resource("home.timeline.kind.dayCount \(String(days))")
      } else {
        self.resource("home.timeline.kind.days \(String(days))")
      }
    }
  }

  /// 기념일 목록 행의 오늘 기준 상대 표시. 세는 방식과 무관하게 남으면 "D-n", 지나면 "D+n", 오늘이면 "오늘".
  static func timelineRelative(_ daysFromToday: Int) -> LocalizedStringResource {
    if daysFromToday > 0 {
      self.count(.daysLeft(daysFromToday))
    } else if daysFromToday < 0 {
      self.count(.daysPassed(-daysFromToday))
    } else {
      self.timelineToday
    }
  }

  /// 기념일 목록 행의 날짜 (홈 카드와 같은 양력 + 짧은 요일, "2026년 12월 2일(수)").
  static func timelineDate(_ day: CalendarDay, locale: Locale) -> String {
    self.solarTextWithWeekday(day, locale: locale)
  }

  /// 기념일 목록 행 하나를 VoiceOver 가 한 문장으로 읽는 라벨. 부분을 ", " 로 잇는다.
  /// 오늘: [오늘, 종류(있으면), 날짜], 그 밖: [종류, 날짜, n일 남음·지남]. 날짜는 긴 요일을 붙인다
  /// ("오늘, 1주년, 2026년 12월 2일 수요일", "100일, 2027년 3월 11일 목요일, 99일 남음").
  static func timelineAccessibilityLabel(
    _ row: DDayTimelineRow,
    countingStyle: CountingStyle,
    locale: Locale
  ) -> String {
    let kind = row.mark.map { self.localized(self.timelineKind($0, countingStyle: countingStyle), locale: locale) }
    let date = self.solarTextWithWideWeekday(row.day, locale: locale)
    let parts: [String?] = if row.isToday {
      [self.localized(self.timelineToday, locale: locale), kind, date]
    } else {
      [kind, date, self.localized(self.timelineRelativeSpoken(row.daysFromToday), locale: locale)]
    }
    return parts.compactMap(\.self).joined(separator: ", ")
  }

  /// 상세 [기념일] 행 오른쪽의 다음 기념일 요약 (`DDayTimeline.highlight`).
  /// 오늘이 기념일이면 "오늘 1주년", 아니면 "다음 300일 · D-25"("다음 D-DAY · D-25"). 대상이 없으면 nil(화살표만).
  static func timelineSummary(_ row: DDayTimelineRow?, countingStyle: CountingStyle, locale: Locale) -> String? {
    guard let row, let mark = row.mark else { return nil }
    let kind = self.localized(self.timelineKind(mark, countingStyle: countingStyle), locale: locale)
    if row.isToday {
      return self.localized(self.resource("home.timeline.summary.today \(kind)"), locale: locale)
    }
    let relative = self.localized(self.timelineRelative(row.daysFromToday), locale: locale)
    return self.localized(self.resource("home.timeline.summary.next \(kind) \(relative)"), locale: locale)
  }

  /// [기념일] 행을 VoiceOver 가 읽는 값. 오늘이면 화면 문구와 같고, 그 밖은 "다음 300일, 25일 남음".
  static func timelineSummaryAccessibilityValue(
    _ row: DDayTimelineRow?,
    countingStyle: CountingStyle,
    locale: Locale
  ) -> String? {
    guard let row, let mark = row.mark else { return nil }
    if row.isToday {
      return self.timelineSummary(row, countingStyle: countingStyle, locale: locale)
    }
    let kind = self.localized(self.timelineKind(mark, countingStyle: countingStyle), locale: locale)
    let spoken = self.localized(self.timelineRelativeSpoken(row.daysFromToday), locale: locale)
    return self.localized(self.resource("home.timeline.summary.a11y.next \(kind) \(spoken)"), locale: locale)
  }

  /// VoiceOver 용 "n일 남음"·"n일 지남" (영어 단수·복수). 0 은 부르지 않는다.
  private static func timelineRelativeSpoken(_ daysFromToday: Int) -> LocalizedStringResource {
    let days = abs(daysFromToday)
    return switch (daysFromToday > 0, days == 1) {
    case (true, true): self.resource("home.timeline.a11y.daysLeft.one \(String(days))")
    case (true, false): self.resource("home.timeline.a11y.daysLeft.other \(String(days))")
    case (false, true): self.resource("home.timeline.a11y.daysPassed.one \(String(days))")
    case (false, false): self.resource("home.timeline.a11y.daysPassed.other \(String(days))")
    }
  }

  /// 양력 날짜와 긴 요일 ("2026년 12월 2일 수요일", "Wednesday, December 2, 2026"). 요일도 GMT 로 구한다.
  private static func solarTextWithWideWeekday(_ day: CalendarDay, locale: Locale) -> String {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = .gmt
    guard let date = calendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day)) else {
      return self.localized(self.dateUnavailable, locale: locale)
    }
    let weekday = date.formatted(
      Date.FormatStyle(locale: locale, calendar: calendar, timeZone: .gmt).weekday(.wide)
    )
    return self.localized(
      self.resource("home.timeline.a11y.date \(self.solarText(day, locale: locale)) \(weekday)"),
      locale: locale
    )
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

/// 앱 정보 화면 문구. 본체 enum 길이 제한(type_body_length) 때문에 확장으로 나눈다.
extension HomeText {
  static var info: LocalizedStringResource { self.resource("home.info") }
  static var infoClose: LocalizedStringResource { self.resource("home.info.close") }
  static var infoPromises: LocalizedStringResource { self.resource("home.info.promises") }
  static var infoPromiseFree: LocalizedStringResource { self.resource("home.info.promise.free") }
  static var infoPromiseOnDevice: LocalizedStringResource { self.resource("home.info.promise.onDevice") }
  static var infoPromiseNoServer: LocalizedStringResource { self.resource("home.info.promise.noServer") }
  static var infoLicenses: LocalizedStringResource { self.resource("home.info.licenses") }
  static var infoLicensesFooter: LocalizedStringResource { self.resource("home.info.licenses.footer") }
  /// 음력 표 출처의 MIT 라이선스 행 (이름·라이선스 이름).
  static var infoLicenseLunar: LocalizedStringResource { self.resource("home.info.license.lunar") }
  static var infoLicenseLunarKind: LocalizedStringResource { self.resource("home.info.license.lunar.kind") }
  static var infoPrivacyPolicy: LocalizedStringResource { self.resource("home.info.privacyPolicy") }
  static var infoPrivacyPolicyFooter: LocalizedStringResource { self.resource("home.info.privacyPolicy.footer") }
}
