import Foundation
import Testing
@testable import HomeFeature

struct AppInfoLinksTests {
  @Test("처리방침은 Pages 의 privacy.html (스토어 privacy_url 과 같은 주소)")
  func privacyPolicy() {
    #expect(AppInfoLinks.privacyPolicy.absoluteString == "https://zopandagom.github.io/dday-ios/privacy.html")
    #expect(AppInfoLinks.privacyPolicy.scheme == "https")
  }
}
