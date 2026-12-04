import Core
import DDayStoreInterface
import Foundation

/// `DDayRecord` 의 필드 값 사본. 순수 변환과 테스트가 컨테이너 없이 쓰도록 분리한다.
struct DDayRecordFields: Hashable, Sendable {
  var id: UUID
  var title: String
  var dateKind: String
  var dateYear: Int
  var dateMonth: Int
  var dateDay: Int
  var dateIsLeapMonth: Bool
  var repeatRule: String
  var countingStyle: String
  /// D-day 당일 포함. 쓰기는 정규화된 `DDaySchedule.includesStartDay`, 읽기는 `DDaySchedule` 가 다시 정규화한다.
  var countingIncludesStartDay: Bool
  var reminderIsEnabled: Bool
  var reminderDaysBefore: [Int]
  var reminderDisabledDaysBefore: [Int]
  var reminderDDayIsEnabled: Bool
  var reminderEveryHundredDays: Bool
  /// nil = 범주 날짜 필드가 없던 옛 행 (읽기 규칙은 `DDayRecordMapping.dDay(from:…)`). 쓰기는 늘 non-nil.
  var reminderHundredDayDaysBefore: [Int]?
  var reminderAnniversaries: Bool
  /// nil = 옛 행. 위와 같다.
  var reminderAnniversaryDaysBefore: [Int]?
  var reminderHour: Int
  var reminderMinute: Int
  var createdAt: Date
  var updatedAt: Date
  /// 폴더 id. 쓰기는 그대로 옮기고, 읽기는 `dDay(from:…)` 가 정규화한다.
  var folderID: UUID?
  /// 목록 카드·상세 나이 표시. 그대로 옮긴다.
  var showsAge: Bool
}

/// 저장값 ↔ Core 값 변환.
///
/// - 저장 문자열은 여기에 리터럴로 적는다. Core enum 의 `rawValue` 를 쓰지 않아 Core 의 case 이름이 바뀌어도
///   저장 형식이 바뀌지 않는다. 쓰기 `switch` 는 `default` 없이 써서 Core 에 case 가 늘면 컴파일 에러가 난다.
/// - 원칙: 쓰기가 만들 수 있는 값은 모두 읽는다. 읽기 실패(`nil`)는 쓰기가 만들 수 없는 값(모르는 문자열,
///   없는 양력 날짜, 양력인데 윤달 표시, 범위 밖 시각)에만 한다. 음력 날짜는 유효성을 보지 않는다
///   (`LunarDate` 는 어떤 정수 조합이든 만들 수 있고 유효성은 쓸 때 `KoreanLunarCalendar` 가 판단한다).
///   알림 날짜도 읽기 실패로 보지 않고 `ReminderCategorySettings` 가 정규화한다 (고정 선택지 밖 값은 버린다. 켜짐은
///   켜진 필드만으로 정한다).
/// - D-day 당일 포함: `countingIncludesStartDay` (그대로 옮긴다, D-day 가 아니면 `DDaySchedule` 가 false 로 정규화).
///   D+·1일째 행에 true 가 있어도 행은 읽는다 (뜻이 모호하지 않아 버리지 않고 꺼짐으로 읽는다).
/// - 알림 전체·시각: `reminderIsEnabled`, `reminderHour`·`reminderMinute`.
/// - 알림 범주 (켜짐 · 켜진 날짜, 날짜는 오름차순):
///   디데이 = `reminderDDayIsEnabled` · `reminderDaysBefore` (나머지 선택지는 `reminderDisabledDaysBefore`, 읽지 않는다),
///   연 단위 = `reminderAnniversaries` · `reminderAnniversaryDaysBefore`,
///   100일 단위 = `reminderEveryHundredDays` · `reminderHundredDayDaysBefore`. 쓰기는 범주 날짜 필드를 늘 채운다.
/// - 옛 행 이어받기 (범주 날짜 필드가 nil, 필드마다 따로 본다): 날짜는 `reminderDaysBefore` 를 복사하고, 켜짐은
///   읽은 세는 방식이 D-day 면 꺼짐(지금까지 기념일 알림이 없었다), D+·1일째면 옛 기념일 토글 값. 디데이 알림 켜짐은
///   선언 기본값(켜짐). 저장하지 않으면 늘 같은 값으로 읽고, 한 번 저장하면 그 뒤로는 저장값 그대로다.
/// - 사진: `photoID`·`photoThumbnail` 이 둘 다 있을 때만 사진이다. 사진 필드는 `DDayRecordFields` 에 넣지 않는다.
/// - 폴더: `folderID` 는 읽을 수 있는 폴더 id 집합에 있을 때만 그대로, 아니면 미분류(nil). 행은 읽는다.
///   쓰기는 draft 의 값을 그대로 옮긴다 (없는 폴더 id 를 nil 로 바꾸는 정규화는 Impl 이 쓰기 전에 한다).
/// - 나이 표시: `showsAge` (그대로 옮긴다).
/// - 기념일 목록 보기: 레코드의 100일 단위·연 단위 보임 두 필드. 사진처럼 `DDayRecordFields` 밖이라
///   편집 저장(`fields(id:draft:…)`·`apply(_:)`)이 덮지 않는다. 읽기는 `timelineFilter(hundredDays:anniversaries:)` 로
///   구해 `dDay(from:…)` 에 넘긴다.
enum DDayRecordMapping {
  static func fields(id: UUID, draft: DDayDraft, createdAt: Date, updatedAt: Date) -> DDayRecordFields {
    let dateKind: String
    let year: Int
    let month: Int
    let day: Int
    let isLeapMonth: Bool
    switch draft.schedule.date {
    case let .solar(solar):
      dateKind = DateKind.solar
      (year, month, day, isLeapMonth) = (solar.year, solar.month, solar.day, false)
    case let .lunar(lunar):
      dateKind = DateKind.lunar
      (year, month, day, isLeapMonth) = (lunar.year, lunar.month, lunar.day, lunar.isLeapMonth)
    }
    return DDayRecordFields(
      id: id,
      title: draft.title,
      dateKind: dateKind,
      dateYear: year,
      dateMonth: month,
      dateDay: day,
      dateIsLeapMonth: isLeapMonth,
      repeatRule: self.string(for: draft.schedule.repeatRule),
      countingStyle: self.string(for: draft.schedule.countingStyle),
      countingIncludesStartDay: draft.schedule.includesStartDay,
      reminderIsEnabled: draft.reminder.isEnabled,
      reminderDaysBefore: draft.reminder.dDay.enabledDaysBefore.sorted(),
      reminderDisabledDaysBefore: ReminderSettings.daysBeforeChoices
        .filter { !draft.reminder.dDay.enabledDaysBefore.contains($0) },
      reminderDDayIsEnabled: draft.reminder.dDay.isEnabled,
      reminderEveryHundredDays: draft.reminder.hundredDays.isEnabled,
      reminderHundredDayDaysBefore: draft.reminder.hundredDays.enabledDaysBefore.sorted(),
      reminderAnniversaries: draft.reminder.anniversary.isEnabled,
      reminderAnniversaryDaysBefore: draft.reminder.anniversary.enabledDaysBefore.sorted(),
      reminderHour: draft.reminder.time.hour,
      reminderMinute: draft.reminder.time.minute,
      createdAt: createdAt,
      updatedAt: updatedAt,
      folderID: draft.folderID,
      showsAge: draft.showsAge
    )
  }

  static func fields(of dDay: DDay) -> DDayRecordFields {
    self.fields(id: dDay.id, draft: dDay.draft, createdAt: dDay.createdAt, updatedAt: dDay.updatedAt)
  }

  /// 행의 사진 필드 → 목록용 사진. 둘 다 있으면 사진, 하나라도 없으면 nil (행은 읽는다).
  static func photo(id: UUID?, thumbnail: Data?) -> DDayPhoto? {
    guard let id, let thumbnail else { return nil }
    return DDayPhoto(id: id, thumbnail: thumbnail)
  }

  /// 행의 기념일 목록 보기 필드 → 체크 값.
  static func timelineFilter(hundredDays: Bool, anniversaries: Bool) -> DDayTimelineFilter {
    DDayTimelineFilter(showsHundredDays: hundredDays, showsAnniversaries: anniversaries)
  }

  /// 읽을 수 없는 값이면 nil. 사진은 `photo(id:thumbnail:)` 로 따로 구해 넘긴다 (사진 필드는 `DDayRecordFields` 밖).
  /// - Parameter folderIDs: 읽을 수 있는 폴더 id 전부. `fields.folderID` 가 여기 없으면 미분류(nil)로 읽는다.
  ///   빼먹지 않도록 기본값을 두지 않는다.
  /// - Parameter timelineFilter: 기념일 목록 보기 (`DDayRecordFields` 밖, `timelineFilter(hundredDays:anniversaries:)`).
  ///   같은 이유로 기본값을 두지 않는다.
  static func dDay(
    from fields: DDayRecordFields,
    photo: DDayPhoto? = nil,
    folderIDs: Set<UUID>,
    timelineFilter: DDayTimelineFilter
  ) -> DDay? {
    guard let date = self.date(from: fields),
          let repeatRule = self.repeatRule(from: fields.repeatRule),
          let countingStyle = self.countingStyle(from: fields.countingStyle),
          let time = TimeOfDay(hour: fields.reminderHour, minute: fields.reminderMinute)
    else {
      return nil
    }
    return DDay(
      id: fields.id,
      title: fields.title,
      schedule: DDaySchedule(
        date: date,
        repeatRule: repeatRule,
        countingStyle: countingStyle,
        includesStartDay: fields.countingIncludesStartDay
      ),
      reminder: self.reminder(from: fields, time: time, countingStyle: countingStyle),
      createdAt: fields.createdAt,
      updatedAt: fields.updatedAt,
      photo: photo,
      folderID: fields.folderID.flatMap { folderIDs.contains($0) ? $0 : nil },
      showsAge: fields.showsAge,
      timelineFilter: timelineFilter
    )
  }

  /// 알림 설정. 범주 날짜 필드가 nil 인 옛 행은 타입 주석의 이어받기 규칙대로 읽는다.
  private static func reminder(
    from fields: DDayRecordFields,
    time: TimeOfDay,
    countingStyle: CountingStyle
  ) -> ReminderSettings {
    func category(isEnabled: Bool, daysBefore: [Int]?) -> ReminderCategorySettings {
      guard let daysBefore else {
        return ReminderCategorySettings(
          isEnabled: countingStyle == .dDay ? false : isEnabled,
          enabledDaysBefore: Set(fields.reminderDaysBefore)
        )
      }
      return ReminderCategorySettings(isEnabled: isEnabled, enabledDaysBefore: Set(daysBefore))
    }
    return ReminderSettings(
      isEnabled: fields.reminderIsEnabled,
      time: time,
      dDay: ReminderCategorySettings(
        isEnabled: fields.reminderDDayIsEnabled,
        enabledDaysBefore: Set(fields.reminderDaysBefore)
      ),
      anniversary: category(isEnabled: fields.reminderAnniversaries, daysBefore: fields.reminderAnniversaryDaysBefore),
      hundredDays: category(isEnabled: fields.reminderEveryHundredDays, daysBefore: fields.reminderHundredDayDaysBefore)
    )
  }

  // MARK: - 저장 문자열 (V1, 출시 뒤 바꾸지 않는다)

  enum DateKind {
    static let solar = "solar"
    static let lunar = "lunar"
  }

  static func string(for repeatRule: RepeatRule) -> String {
    switch repeatRule {
    case .none: "none"
    case .yearly: "yearly"
    }
  }

  static func string(for countingStyle: CountingStyle) -> String {
    switch countingStyle {
    case .dDay: "dDay"
    case .dPlus: "dPlus"
    case .dayOne: "dayOne"
    }
  }

  private static func repeatRule(from string: String) -> RepeatRule? {
    switch string {
    case "none": RepeatRule.none
    case "yearly": .yearly
    default: nil
    }
  }

  private static func countingStyle(from string: String) -> CountingStyle? {
    switch string {
    case "dDay": .dDay
    case "dPlus": .dPlus
    case "dayOne": .dayOne
    default: nil
    }
  }

  private static func date(from fields: DDayRecordFields) -> DDayDate? {
    switch fields.dateKind {
    case DateKind.solar:
      guard !fields.dateIsLeapMonth,
            let solar = CalendarDay(year: fields.dateYear, month: fields.dateMonth, day: fields.dateDay)
      else {
        return nil
      }
      return .solar(solar)
    case DateKind.lunar:
      return .lunar(
        LunarDate(
          year: fields.dateYear,
          month: fields.dateMonth,
          day: fields.dateDay,
          isLeapMonth: fields.dateIsLeapMonth
        )
      )
    default:
      return nil
    }
  }
}
