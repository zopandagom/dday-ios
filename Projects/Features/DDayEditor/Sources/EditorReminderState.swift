import Core
import DDayStoreInterface

/// 편집 화면의 알림 입력. `DDayEditorModel` 이 `reminder` 로 하나 갖는다.
///
/// - 전체 스위치·공통 시각·범주 3개(켜짐 + 켜진 날짜)를 따로 둔다. 전체나 범주를 꺼도 아래 값(범주·날짜·시각)은 남긴다.
///   화면에 숨은 범주(`DDayEditorModel.visibleReminderCategories` 밖)도 값은 남기고 저장한다.
/// - 연·100일 단위 켜짐은 `followsCountingStyleDefaults` 인 동안 세는 방식 기본값(`ReminderSettings.defaults(for:)`)을
///   따라간다. 추가 모드 true, 수정 모드 false 로 열고, 사용자가 연·100일 단위 범주 스위치를 한 번 바꾸면 false
///   (그 뒤로는 세는 방식이 바뀌어도 값을 건드리지 않는다).
/// - 편집 phase 와 범주 노출은 보지 않는다 (`DDayEditorModel` 의 이벤트가 본다).
public struct EditorReminderState: Equatable, Sendable {
  /// 알림 전체 스위치.
  public private(set) var isEnabled: Bool
  /// 공통 알림 시각.
  public private(set) var time: TimeOfDay
  public private(set) var dDay: ReminderCategorySettings
  public private(set) var anniversary: ReminderCategorySettings
  public private(set) var hundredDays: ReminderCategorySettings
  public private(set) var followsCountingStyleDefaults: Bool

  init(settings: ReminderSettings, followsCountingStyleDefaults: Bool) {
    self.isEnabled = settings.isEnabled
    self.time = settings.time
    self.dDay = settings.dDay
    self.anniversary = settings.anniversary
    self.hundredDays = settings.hundredDays
    self.followsCountingStyleDefaults = followsCountingStyleDefaults
  }

  /// 저장할 알림 값. 숨은 범주 값도 그대로 넣는다.
  var settings: ReminderSettings {
    ReminderSettings(
      isEnabled: self.isEnabled,
      time: self.time,
      dDay: self.dDay,
      anniversary: self.anniversary,
      hundredDays: self.hundredDays
    )
  }

  /// 범주 하나의 알림 값.
  func category(_ category: ReminderCategory) -> ReminderCategorySettings {
    switch category {
    case .dDay: self.dDay
    case .anniversary: self.anniversary
    case .hundredDays: self.hundredDays
    }
  }

  /// 전체 켜짐만 바꾼다. 범주·날짜·시각은 그대로.
  mutating func setEnabled(_ isEnabled: Bool) {
    self.isEnabled = isEnabled
  }

  mutating func setTime(_ time: TimeOfDay) {
    self.time = time
  }

  /// 범주 켜짐을 바꾼다 (날짜는 그대로). 연·100일 단위면 그 뒤로 세는 방식 기본값을 따라가지 않는다.
  mutating func setCategoryEnabled(_ category: ReminderCategory, isEnabled: Bool) {
    let current = self.category(category)
    self.set(category, ReminderCategorySettings(isEnabled: isEnabled, enabledDaysBefore: current.enabledDaysBefore))
    if category != .dDay {
      self.followsCountingStyleDefaults = false
    }
  }

  /// 그 범주의 날짜 하나의 켜짐을 바꾼다. 고정 선택지(`ReminderSettings.daysBeforeChoices`) 밖이면 무시.
  /// 범주·전체 켜짐은 보지 않는다.
  mutating func setDay(category: ReminderCategory, daysBefore: Int, isEnabled: Bool) {
    guard ReminderSettings.daysBeforeChoices.contains(daysBefore) else { return }
    let current = self.category(category)
    var days = current.enabledDaysBefore
    if isEnabled {
      days.insert(daysBefore)
    } else {
      days.remove(daysBefore)
    }
    self.set(category, ReminderCategorySettings(isEnabled: current.isEnabled, enabledDaysBefore: days))
  }

  /// 세는 방식이 바뀌었다. `followsCountingStyleDefaults` 면 연·100일 단위 켜짐을 새 방식의 기본값으로 바꾼다
  /// (날짜는 그대로). 아니면 아무것도 바꾸지 않는다.
  mutating func countingStyleChanged(to style: CountingStyle) {
    guard self.followsCountingStyleDefaults else { return }
    let defaults = ReminderSettings.defaults(for: style)
    self.anniversary = ReminderCategorySettings(
      isEnabled: defaults.anniversary.isEnabled,
      enabledDaysBefore: self.anniversary.enabledDaysBefore
    )
    self.hundredDays = ReminderCategorySettings(
      isEnabled: defaults.hundredDays.isEnabled,
      enabledDaysBefore: self.hundredDays.enabledDaysBefore
    )
  }

  private mutating func set(_ category: ReminderCategory, _ settings: ReminderCategorySettings) {
    switch category {
    case .dDay: self.dDay = settings
    case .anniversary: self.anniversary = settings
    case .hundredDays: self.hundredDays = settings
    }
  }
}
