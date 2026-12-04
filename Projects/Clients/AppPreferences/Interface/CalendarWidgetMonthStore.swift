import Core

/// 달력 위젯이 넘겨 둔 달. 위젯 확장이 자기 저장 공간에만 남긴다 (앱은 부르지 않는다).
public struct CalendarWidgetMonthRecord: Hashable, Sendable {
  /// 보는 달.
  public let month: CalendarMonth
  /// 넘긴 날 (넘길 때 기기 시간대의 오늘). 오늘과 다르면 이번 달로 본다 (WidgetFeature `CalendarWidgetPaging`).
  public let turnedOn: CalendarDay

  public init(month: CalendarMonth, turnedOn: CalendarDay) {
    self.month = month
    self.turnedOn = turnedOn
  }
}

/// 달력 위젯이 넘겨 둔 달을 읽고 남기는 좁은 입구 (docs/PRODUCT.md §2 "위젯").
/// `AppPreferencesClientImpl`·Fake 가 `AppPreferencesClient` 와 함께 따르지만, 위젯 확장(WidgetFeature `apply`·확장
/// `WidgetStore`)만 이 타입으로 받아 부른다. 앱은 부르지 않는다. 확장이 만든 Impl 은 확장 프로세스의 `.standard`
/// (확장 자기 저장 공간)라 앱 값과 섞이지 않는다. 동기이고 실패가 없다(`AppPreferencesClient` 와 같은 약속).
public protocol CalendarWidgetMonthStore: Sendable {
  /// 달력 위젯이 넘겨 둔 달. 없거나 읽을 수 없는 값이면 nil.
  func calendarWidgetMonth() -> CalendarWidgetMonthRecord?
  /// 남긴다. nil 이면 지운다.
  func setCalendarWidgetMonth(_ record: CalendarWidgetMonthRecord?)
}
