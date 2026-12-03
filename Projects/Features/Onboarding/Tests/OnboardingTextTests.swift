import Foundation
import Testing
@testable import OnboardingFeature

struct OnboardingTextTests {
  static let korean = Locale(identifier: "ko_KR")
  static let english = Locale(identifier: "en_US")

  func text(_ resource: LocalizedStringResource, _ locale: Locale) -> String {
    var resource = resource
    resource.locale = locale
    return String(localized: resource)
  }

  @Test(
    "버튼·약속 문구 (ko·en)",
    arguments: [
      (OnboardingText.next, "다음", "Next"),
      (OnboardingText.skip, "건너뛰기", "Skip"),
      (OnboardingText.allowNotifications, "알림 받기", "Turn On Notifications"),
      (OnboardingText.later, "나중에", "Not Now"),
      (OnboardingText.start, "시작하기", "Get Started"),
      (
        OnboardingText.promiseOnDevice,
        "디데이와 사진은 이 기기 안에만 저장해요 (직접 공유한 디데이 링크만 밖으로 나가요)",
        "Your D-Days and photos are saved only on this device (only D-Day links you share leave it)"
      ),
      (OnboardingText.promiseFree, "완전 무료, 광고 없음", "Completely free, no ads"),
    ]
  )
  func buttonTexts(resource: LocalizedStringResource, korean: String, english: String) {
    #expect(self.text(resource, Self.korean) == korean)
    #expect(self.text(resource, Self.english) == english)
  }

  @Test(
    "장 제목 (ko·en)",
    arguments: [
      (OnboardingPage.dDays, "소중한 날을 세어 보세요", "Count Down to Days That Matter"),
      (.folders, "폴더로 깔끔하게", "Organize with Folders"),
      (.notifications, "잊지 않게 알려 드릴게요", "We'll Remind You"),
    ]
  )
  func titles(page: OnboardingPage, korean: String, english: String) {
    #expect(self.text(OnboardingText.title(page), Self.korean) == korean)
    #expect(self.text(OnboardingText.title(page), Self.english) == english)
  }

  @Test(
    "장 설명 (ko·en)",
    arguments: [
      (
        OnboardingPage.dDays,
        "디데이를 만들고 좋아하는 사진을 붙여 예쁜 카드로 모아 봐요.",
        "Create D-Days, add your favorite photos, and keep them as pretty cards."
      ),
      (
        .folders,
        "생일·가족·연인처럼 폴더로 묶어 한눈에 봐요.",
        "Group your days into folders like Birthday, Family, and Couple."
      ),
      (
        .notifications,
        "기본으로 7일 전·2일 전·당일 오전 9시에 알려 드려요. 디데이마다 바꿀 수 있어요.",
        "By default, you'll get reminders 7 days before, 2 days before, and on the day at 9 AM. "
          + "You can change them for each D-Day."
      ),
    ]
  )
  func messages(page: OnboardingPage, korean: String, english: String) {
    #expect(self.text(OnboardingText.message(page), Self.korean) == korean)
    #expect(self.text(OnboardingText.message(page), Self.english) == english)
  }

  @Test(
    "장 표시 접근성 문구 (ko·en)",
    arguments: [
      (OnboardingPage.dDays, "전체 3장 중 1장", "Page 1 of 3"),
      (.folders, "전체 3장 중 2장", "Page 2 of 3"),
      (.notifications, "전체 3장 중 3장", "Page 3 of 3"),
    ]
  )
  func pageIndicator(page: OnboardingPage, korean: String, english: String) {
    #expect(self.text(OnboardingText.pageIndicator(page), Self.korean) == korean)
    #expect(self.text(OnboardingText.pageIndicator(page), Self.english) == english)
  }
}
