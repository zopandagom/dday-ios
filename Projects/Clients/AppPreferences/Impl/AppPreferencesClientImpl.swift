import AppPreferencesInterface
import Foundation

/// `AppPreferencesClient`·`CalendarWidgetMonthStore` 의 UserDefaults 구현. 키는 `AppPreferencesKey`, 값은 Bool 과
/// 달력 위젯 기록 사전(`CalendarWidgetMonthCoding`). 앱은 suite 없이(앱의 `.standard`), 위젯 확장도 suite 없이(확장 자기
/// `.standard`) 만든다. App Group suite 는 넘기지 않는다 (docs/PRODUCT.md §2 "위젯").
///
/// UserDefaults 인스턴스를 프로퍼티로 두지 않고 suite 이름만 들고 부를 때마다 만든다:
/// `UserDefaults` 는 Sendable 이 아니라(iOS 27.2 SDK, Swift 6) 저장하면 이 타입이 Sendable 이 될 수 없다.
/// 쓴 직후 강제 종료해도 남으므로(iOS 27 시뮬레이터 실행 값) `synchronize()` 는 부르지 않는다.
public struct AppPreferencesClientImpl: AppPreferencesClient, CalendarWidgetMonthStore {
  private let suiteName: String?

  /// - Parameter suiteName: nil 이면 `.standard`. 테스트는 고유한 suite 이름을 넘긴다.
  ///   유효하지 않은 이름(예: 메인 번들 id)이면 `UserDefaults(suiteName:)` 가 nil 이라 `.standard` 를 쓴다.
  public init(suiteName: String? = nil) {
    self.suiteName = suiteName
  }

  public func hasCompletedOnboarding() -> Bool {
    self.defaults.bool(forKey: AppPreferencesKey.onboardingCompleted)
  }

  public func markOnboardingCompleted() {
    self.defaults.set(true, forKey: AppPreferencesKey.onboardingCompleted)
  }

  public func showsLunarInCalendar() -> Bool {
    self.defaults.bool(forKey: AppPreferencesKey.calendarShowsLunar)
  }

  public func setShowsLunarInCalendar(_ isOn: Bool) {
    self.defaults.set(isOn, forKey: AppPreferencesKey.calendarShowsLunar)
  }

  public func calendarWidgetMonth() -> CalendarWidgetMonthRecord? {
    CalendarWidgetMonthCoding.decode(self.defaults.object(forKey: AppPreferencesKey.calendarWidgetMonth))
  }

  public func setCalendarWidgetMonth(_ record: CalendarWidgetMonthRecord?) {
    if let record {
      self.defaults.set(CalendarWidgetMonthCoding.encode(record), forKey: AppPreferencesKey.calendarWidgetMonth)
    } else {
      self.defaults.removeObject(forKey: AppPreferencesKey.calendarWidgetMonth)
    }
  }

  private var defaults: UserDefaults {
    self.suiteName.flatMap(UserDefaults.init(suiteName:)) ?? .standard
  }
}

/// UserDefaults 키. 바꾸면 남긴 값을 잃는다(안내를 본 사용자에게 안내가 다시 보이고, 켜 둔 음력 보기가 꺼지고,
/// 달력 위젯이 넘겨 둔 달이 이번 달로 돌아간다(무해)).
enum AppPreferencesKey {
  /// 첫 실행 안내를 끝냄 (Bool, 없으면 false).
  static let onboardingCompleted = "onboarding.completed"
  /// 달력 [음력 보기] 켬 (Bool, 없으면 false).
  static let calendarShowsLunar = "calendar.showsLunar"
  /// 달력 위젯이 넘겨 둔 달 (`CalendarWidgetMonthCoding` 사전, 없으면 이번 달). 위젯 확장만 자기 저장 공간에 쓴다.
  static let calendarWidgetMonth = "calendarWidget.month"
}
