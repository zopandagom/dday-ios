import Core

/// 알림 범주(`ReminderCategory`) 하나의 설정.
public struct ReminderCategorySettings: Hashable, Sendable {
  /// `false` 면 이 범주 알림 없음. 끈 동안에도 날짜는 남겨 다시 켤 때 쓴다.
  public let isEnabled: Bool
  /// 켜진 알림 날짜. 늘 `ReminderSettings.daysBeforeChoices` 의 부분집합이다 (init 이 밖의 값을 버린다).
  /// 여기 없는 선택지는 꺼짐.
  public let enabledDaysBefore: Set<Int>

  /// 정규화는 여기서만: `enabledDaysBefore` 를 `ReminderSettings.daysBeforeChoices` 와 교집합한다 (선택지 밖 값은
  /// 화면에서 보거나 끌 수 없으므로 버린다). `isEnabled == false` 여도 날짜는 그대로 남긴다.
  public init(isEnabled: Bool = true, enabledDaysBefore: Set<Int>) {
    self.isEnabled = isEnabled
    self.enabledDaysBefore = enabledDaysBefore.intersection(ReminderSettings.daysBeforeChoices)
  }
}

/// 디데이 하나의 알림 설정: 전체 스위치 + 공통 시각 + 범주 3개(디데이 / 연 단위 / 100일 단위).
public struct ReminderSettings: Hashable, Sendable {
  /// 고를 수 있는 알림 날짜 (며칠 전, 오름차순). 0 = 당일, 30 = 30일 전. 범주마다 같은 선택지를 쓴다.
  /// 정규화·저장 매핑·편집 화면이 같은 값을 쓴다. 화면 표시 순서는 화면이 정한다.
  public static let daysBeforeChoices: [Int] = [0, 2, 7, 30]

  /// 전체 스위치. `false` 면 알림 없음. 끈 동안에도 범주·날짜·시각은 남겨 다시 켤 때 쓴다.
  public let isEnabled: Bool
  /// 공통 알림 시각.
  public let time: TimeOfDay
  /// 디데이 알림 (D-day 방식 목표일, D+·1일째 방식 시작일).
  public let dDay: ReminderCategorySettings
  /// 연 단위 알림 (N주년).
  public let anniversary: ReminderCategorySettings
  /// 100일 단위 알림.
  public let hundredDays: ReminderCategorySettings

  public init(
    isEnabled: Bool = true,
    time: TimeOfDay,
    dDay: ReminderCategorySettings,
    anniversary: ReminderCategorySettings,
    hundredDays: ReminderCategorySettings
  ) {
    self.isEnabled = isEnabled
    self.time = time
    self.dDay = dDay
    self.anniversary = anniversary
    self.hundredDays = hundredDays
  }

  public subscript(category: ReminderCategory) -> ReminderCategorySettings {
    switch category {
    case .dDay: self.dDay
    case .anniversary: self.anniversary
    case .hundredDays: self.hundredDays
    }
  }

  /// 알림 계획기에 넘길 범주 날짜: 전체·범주가 켜져 있으면 켜진 날짜(오름차순), 아니면 `[]`.
  /// 범주가 이 디데이에 적용되는지는 보지 않는다 (계획기가 `ReminderCategory.isApplicable` 로 본다).
  /// 알림 예약은 `ReminderModel`(Feature Reminder, `ReminderRequestBuilder`)이 범주마다 이 값을 `ReminderSource` 에 넘긴다.
  public func scheduledDaysBefore(for category: ReminderCategory) -> [Int] {
    let settings = self[category]
    guard self.isEnabled, settings.isEnabled else { return [] }
    return settings.enabledDaysBefore.sorted()
  }

  /// 예약할 알림이 있을 수 있는지: 이 디데이에 적용되는 범주(`ReminderCategory.isApplicable`) 중
  /// `scheduledDaysBefore(for:)` 가 비지 않은 것이 있으면 true. 권한 요청(App)과 거부 안내(편집)가 쓴다.
  public func hasScheduledReminders(for schedule: DDaySchedule, today: CalendarDay) -> Bool {
    ReminderCategory.allCases.contains { category in
      category.isApplicable(to: schedule, today: today) && !self.scheduledDaysBefore(for: category).isEmpty
    }
  }

  /// 새 디데이 기본값: 전체 켜짐, 오전 9시(`TimeOfDay.defaultReminderTime`), 세 범주 모두 당일·2일 전·7일 전
  /// (30일 전 꺼짐). 디데이 알림은 켜짐, 연·100일 단위는 D-day 방식이면 꺼짐(지금까지 기념일 알림이 없었고 목표일까지
  /// 세는 용도가 많다), D+·1일째 방식이면 켜짐. 꺼진 범주에도 날짜를 넣어 두어 켜면 바로 쓴다.
  public static func defaults(for countingStyle: CountingStyle) -> ReminderSettings {
    let days: Set = [0, 2, 7]
    let remindsMilestones = countingStyle != .dDay
    return ReminderSettings(
      time: .defaultReminderTime,
      dDay: ReminderCategorySettings(enabledDaysBefore: days),
      anniversary: ReminderCategorySettings(isEnabled: remindsMilestones, enabledDaysBefore: days),
      hundredDays: ReminderCategorySettings(isEnabled: remindsMilestones, enabledDaysBefore: days)
    )
  }

  /// D-day 방식 새 디데이 기본값 (`defaults(for: .dDay)`). 예제·테스트·`DDayDraft` 기본 인자가 쓴다.
  public static let `default` = ReminderSettings.defaults(for: .dDay)
}
