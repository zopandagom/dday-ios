import AppPreferencesInterface
import Core
import Foundation
import Testing
@testable import AppPreferencesImpl

/// 각 테스트가 고유한 suite 를 쓰고 끝에 지운다 (`.standard` 와 다른 테스트에 영향 없음).
struct AppPreferencesClientImplTests {
  private func withSuite(_ body: (String) throws -> Void) rethrows {
    let suiteName = "com.zopandagom.dday.tests.\(UUID().uuidString)"
    defer { UserDefaults(suiteName: suiteName)?.removePersistentDomain(forName: suiteName) }
    try body(suiteName)
  }

  @Test("처음은 안내를 끝내지 않음")
  func initiallyNotCompleted() {
    self.withSuite { suiteName in
      #expect(!AppPreferencesClientImpl(suiteName: suiteName).hasCompletedOnboarding())
    }
  }

  @Test("끝냄을 남기면 true, 두 번 남겨도 true")
  func markCompleted() {
    self.withSuite { suiteName in
      let preferences = AppPreferencesClientImpl(suiteName: suiteName)
      preferences.markOnboardingCompleted()
      #expect(preferences.hasCompletedOnboarding())
      preferences.markOnboardingCompleted()
      #expect(preferences.hasCompletedOnboarding())
    }
  }

  @Test("같은 suite 의 새 인스턴스가 남긴 값을 읽는다")
  func persistsAcrossInstances() {
    self.withSuite { suiteName in
      AppPreferencesClientImpl(suiteName: suiteName).markOnboardingCompleted()
      #expect(AppPreferencesClientImpl(suiteName: suiteName).hasCompletedOnboarding())
    }
  }

  @Test("다른 suite 에는 영향이 없다")
  func isolatedBySuite() {
    self.withSuite { first in
      self.withSuite { second in
        AppPreferencesClientImpl(suiteName: first).markOnboardingCompleted()
        #expect(!AppPreferencesClientImpl(suiteName: second).hasCompletedOnboarding())
      }
    }
  }

  @Test("키 이름은 onboarding.completed 이고 Bool 로 남는다")
  func storedKeyAndType() throws {
    try self.withSuite { suiteName in
      #expect(AppPreferencesKey.onboardingCompleted == "onboarding.completed")
      AppPreferencesClientImpl(suiteName: suiteName).markOnboardingCompleted()
      let defaults = try #require(UserDefaults(suiteName: suiteName))
      #expect(defaults.object(forKey: "onboarding.completed") as? Bool == true)
    }
  }

  @Test("음력 보기는 처음 꺼짐")
  func lunarInitiallyOff() {
    self.withSuite { suiteName in
      #expect(!AppPreferencesClientImpl(suiteName: suiteName).showsLunarInCalendar())
    }
  }

  @Test("음력 보기 켬·끔 왕복")
  func lunarRoundTrip() {
    self.withSuite { suiteName in
      let preferences = AppPreferencesClientImpl(suiteName: suiteName)
      preferences.setShowsLunarInCalendar(true)
      #expect(preferences.showsLunarInCalendar())
      preferences.setShowsLunarInCalendar(false)
      #expect(!preferences.showsLunarInCalendar())
    }
  }

  @Test("같은 suite 의 새 인스턴스가 남긴 음력 보기 값을 읽는다")
  func lunarPersistsAcrossInstances() {
    self.withSuite { suiteName in
      AppPreferencesClientImpl(suiteName: suiteName).setShowsLunarInCalendar(true)
      #expect(AppPreferencesClientImpl(suiteName: suiteName).showsLunarInCalendar())
    }
  }

  @Test("음력 보기 키 이름은 calendar.showsLunar 이고 Bool 로 남는다")
  func lunarStoredKeyAndType() throws {
    try self.withSuite { suiteName in
      #expect(AppPreferencesKey.calendarShowsLunar == "calendar.showsLunar")
      AppPreferencesClientImpl(suiteName: suiteName).setShowsLunarInCalendar(true)
      let defaults = try #require(UserDefaults(suiteName: suiteName))
      #expect(defaults.object(forKey: "calendar.showsLunar") as? Bool == true)
      AppPreferencesClientImpl(suiteName: suiteName).setShowsLunarInCalendar(false)
      #expect(defaults.object(forKey: "calendar.showsLunar") as? Bool == false)
    }
  }

  @Test("음력 보기와 안내 표시는 서로 독립이다")
  func lunarIndependentOfOnboarding() {
    self.withSuite { suiteName in
      let preferences = AppPreferencesClientImpl(suiteName: suiteName)
      preferences.setShowsLunarInCalendar(true)
      #expect(!preferences.hasCompletedOnboarding())
      preferences.markOnboardingCompleted()
      #expect(preferences.showsLunarInCalendar())
      preferences.setShowsLunarInCalendar(false)
      #expect(preferences.hasCompletedOnboarding())
    }
  }

  // MARK: - 달력 위젯 기록

  private var record: CalendarWidgetMonthRecord? {
    guard let month = CalendarMonth(year: 2027, month: 1), let day = CalendarDay(year: 2026, month: 12, day: 4) else {
      return nil
    }
    return CalendarWidgetMonthRecord(month: month, turnedOn: day)
  }

  @Test("달력 위젯 기록은 처음 없음")
  func calendarWidgetMonthInitiallyNil() {
    self.withSuite { suiteName in
      #expect(AppPreferencesClientImpl(suiteName: suiteName).calendarWidgetMonth() == nil)
    }
  }

  @Test("달력 위젯 기록을 쓰고 읽으면 같고, 새 인스턴스도 읽는다")
  func calendarWidgetMonthRoundTrip() throws {
    let record = try #require(self.record)
    self.withSuite { suiteName in
      AppPreferencesClientImpl(suiteName: suiteName).setCalendarWidgetMonth(record)
      #expect(AppPreferencesClientImpl(suiteName: suiteName).calendarWidgetMonth() == record)
    }
  }

  @Test("달력 위젯 기록에 nil 을 쓰면 키가 지워진다")
  func calendarWidgetMonthCleared() throws {
    let record = try #require(self.record)
    try self.withSuite { suiteName in
      #expect(AppPreferencesKey.calendarWidgetMonth == "calendarWidget.month")
      let preferences = AppPreferencesClientImpl(suiteName: suiteName)
      preferences.setCalendarWidgetMonth(record)
      let defaults = try #require(UserDefaults(suiteName: suiteName))
      #expect(defaults.object(forKey: "calendarWidget.month") is [String: Int])
      preferences.setCalendarWidgetMonth(nil)
      #expect(preferences.calendarWidgetMonth() == nil)
      #expect(defaults.object(forKey: "calendarWidget.month") == nil)
    }
  }

  @Test("달력 위젯 기록은 첫 실행 안내·음력 보기와 독립이다")
  func calendarWidgetMonthIndependent() throws {
    let record = try #require(self.record)
    self.withSuite { suiteName in
      let preferences = AppPreferencesClientImpl(suiteName: suiteName)
      preferences.markOnboardingCompleted()
      preferences.setCalendarWidgetMonth(record)
      #expect(preferences.hasCompletedOnboarding())
      #expect(!preferences.showsLunarInCalendar())
      preferences.setCalendarWidgetMonth(nil)
      #expect(preferences.hasCompletedOnboarding())
    }
  }
}
