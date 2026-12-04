import AppPreferencesInterface
import Synchronization

/// 메모리에 표시를 두는 앱 설정 Fake. 호출 사이 상태가 남아 class + Mutex 다.
///
/// - `hasCompletedOnboarding`: 지금 표시 (init 값, `markOnboardingCompleted` 뒤 true).
/// - `markOnboardingCompleted`: 횟수를 세고 표시를 true 로 둔다.
/// - `showsLunarInCalendar`: 지금 값 (init 값, `setShowsLunarInCalendar` 뒤 마지막 값).
/// - `setShowsLunarInCalendar`: 횟수(`setShowsLunarCount`)와 마지막으로 넘긴 값(`lastSetShowsLunar`)을 남긴다.
/// - `calendarWidgetMonth`: 지금 기록 (init 값, `setCalendarWidgetMonth` 뒤 마지막 값. nil 이면 지움).
/// - `setCalendarWidgetMonth`: 쓴 값을 순서대로 `calendarWidgetMonthWrites` 에 남긴다 (nil = 지움).
public final class AppPreferencesClientFake: AppPreferencesClient, CalendarWidgetMonthStore {
  private struct State {
    var isOnboardingCompleted: Bool
    var markCount = 0
    var showsLunarInCalendar: Bool
    var setShowsLunarCount = 0
    var lastSetShowsLunar: Bool?
    var calendarWidgetMonth: CalendarWidgetMonthRecord?
    var calendarWidgetMonthWrites: [CalendarWidgetMonthRecord?] = []
  }

  private let state: Mutex<State>

  public init(
    isOnboardingCompleted: Bool = false,
    showsLunarInCalendar: Bool = false,
    calendarWidgetMonth: CalendarWidgetMonthRecord? = nil
  ) {
    self.state = Mutex(State(
      isOnboardingCompleted: isOnboardingCompleted,
      showsLunarInCalendar: showsLunarInCalendar,
      calendarWidgetMonth: calendarWidgetMonth
    ))
  }

  /// `markOnboardingCompleted` 를 부른 횟수.
  public var markCount: Int {
    self.state.withLock { $0.markCount }
  }

  /// `setShowsLunarInCalendar` 를 부른 횟수.
  public var setShowsLunarCount: Int {
    self.state.withLock { $0.setShowsLunarCount }
  }

  /// `setShowsLunarInCalendar` 에 마지막으로 넘긴 값. 부른 적 없으면 nil.
  public var lastSetShowsLunar: Bool? {
    self.state.withLock { $0.lastSetShowsLunar }
  }

  /// `setCalendarWidgetMonth` 에 넘긴 값들 (부른 순서, nil = 지움).
  public var calendarWidgetMonthWrites: [CalendarWidgetMonthRecord?] {
    self.state.withLock { $0.calendarWidgetMonthWrites }
  }

  public func hasCompletedOnboarding() -> Bool {
    self.state.withLock { $0.isOnboardingCompleted }
  }

  public func markOnboardingCompleted() {
    self.state.withLock { state in
      state.isOnboardingCompleted = true
      state.markCount += 1
    }
  }

  public func showsLunarInCalendar() -> Bool {
    self.state.withLock { $0.showsLunarInCalendar }
  }

  public func setShowsLunarInCalendar(_ isOn: Bool) {
    self.state.withLock { state in
      state.showsLunarInCalendar = isOn
      state.setShowsLunarCount += 1
      state.lastSetShowsLunar = isOn
    }
  }

  public func calendarWidgetMonth() -> CalendarWidgetMonthRecord? {
    self.state.withLock { $0.calendarWidgetMonth }
  }

  public func setCalendarWidgetMonth(_ record: CalendarWidgetMonthRecord?) {
    self.state.withLock { state in
      state.calendarWidgetMonth = record
      state.calendarWidgetMonthWrites.append(record)
    }
  }
}
