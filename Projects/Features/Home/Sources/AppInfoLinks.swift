import Foundation

/// 앱 정보 시트가 여는 앱 밖 페이지 주소. 레포 `site/` 를 GitHub Pages 로 게시한 것이다
/// (docs/PRODUCT.md §2 "처리방침·지원 페이지", 게시는 `.github/workflows/pages.yml`).
/// 처리방침 주소는 스토어 `fastlane/metadata/<언어>/privacy_url.txt` 와 같아야 한다 (한 페이지에 영어·한국어가 함께 있다).
/// 레포·계정 이름을 바꾸면 이미 깔린 앱의 링크가 깨진다.
enum AppInfoLinks {
  // 고정 리터럴이라 실패하지 않는다. 형식은 AppInfoLinksTests 가 확인한다.
  static let privacyPolicy = URL(string: "https://zopandagom.github.io/dday-ios/privacy.html")!
}
