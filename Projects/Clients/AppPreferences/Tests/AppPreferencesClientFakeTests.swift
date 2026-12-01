import AppPreferencesInterface
import AppPreferencesTesting
import Testing

struct AppPreferencesClientFakeTests {
  @Test("기본은 안내를 끝내지 않음, 남긴 횟수 0")
  func defaultState() {
    let fake = AppPreferencesClientFake()
    #expect(!fake.hasCompletedOnboarding())
    #expect(fake.markCount == 0)
  }

  @Test("init 에서 끝냄으로 둘 수 있다")
  func initiallyCompleted() {
    let fake = AppPreferencesClientFake(isOnboardingCompleted: true)
    #expect(fake.hasCompletedOnboarding())
    #expect(fake.markCount == 0)
  }

  @Test("남기면 true 가 되고 부른 횟수를 센다")
  func markCompleted() {
    let fake = AppPreferencesClientFake()
    fake.markOnboardingCompleted()
    #expect(fake.hasCompletedOnboarding())
    #expect(fake.markCount == 1)
    fake.markOnboardingCompleted()
    #expect(fake.hasCompletedOnboarding())
    #expect(fake.markCount == 2)
  }
}
