import Foundation

/// 첫 실행 안내 문구. 모두 이 모듈의 `Localizable.xcstrings`(ko·en)에서 온다.
/// 키는 `onboarding.` 으로 시작하는 문자열 리터럴로 쓰고, 값은 `\(String(…))` 로만 넣는다 (카탈로그 키의 `%@`).
enum OnboardingText {
  static var next: LocalizedStringResource { self.resource("onboarding.next") }
  static var skip: LocalizedStringResource { self.resource("onboarding.skip") }
  static var allowNotifications: LocalizedStringResource { self.resource("onboarding.notifications.allow") }
  static var later: LocalizedStringResource { self.resource("onboarding.later") }
  static var start: LocalizedStringResource { self.resource("onboarding.start") }
  static var promiseOnDevice: LocalizedStringResource { self.resource("onboarding.folders.promise.onDevice") }
  static var promiseFree: LocalizedStringResource { self.resource("onboarding.folders.promise.free") }

  /// 장 제목.
  static func title(_ page: OnboardingPage) -> LocalizedStringResource {
    switch page {
    case .dDays: self.resource("onboarding.dDays.title")
    case .folders: self.resource("onboarding.folders.title")
    case .notifications: self.resource("onboarding.notifications.title")
    }
  }

  /// 장 설명.
  static func message(_ page: OnboardingPage) -> LocalizedStringResource {
    switch page {
    case .dDays: self.resource("onboarding.dDays.message")
    case .folders: self.resource("onboarding.folders.message")
    case .notifications: self.resource("onboarding.notifications.message")
    }
  }

  /// 장 표시 점의 접근성 문구 ("전체 3장 중 1장").
  static func pageIndicator(_ page: OnboardingPage) -> LocalizedStringResource {
    let current = String(page.rawValue + 1)
    let total = String(OnboardingPage.allCases.count)
    return self.resource("onboarding.pageIndicator \(current) \(total)")
  }

  private static func resource(_ key: String.LocalizationValue) -> LocalizedStringResource {
    LocalizedStringResource(key, bundle: .atURL(Bundle.module.bundleURL))
  }
}
