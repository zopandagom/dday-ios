import ProjectDescription
import ProjectDescriptionHelpers

let project = Project.app(
  infoPlist: [
    "CFBundleDisplayName": "D-Day",
    // 디데이 공유 링크의 앱 전용 주소 (docs/PRODUCT.md §2 "디데이 공유 링크"). App 에만 등록한다(Example 앱이 링크를
    // 가로채지 않게). Core `DDayShareLink.appScheme`·`site/share/share.js` 의 `APP_URL_PREFIX` 와 복제라 바꾸면 함께 고친다.
    "CFBundleURLTypes": [
      ["CFBundleURLName": "com.zopandagom.dday.share", "CFBundleURLSchemes": ["zopandagom-dday"]],
    ],
  ],
  // 디데이 공유 링크의 유니버설 링크 (AASA 는 zopandagom.github.io 레포의 `.well-known/apple-app-site-association`).
  entitlements: ["com.apple.developer.associated-domains": ["applinks:zopandagom.github.io"]],
  dependencies: [
    .feature(.home),
    .feature(.dDayEditor),
    .feature(.folderManager),
    .feature(.reminder),
    .feature(.onboarding),
    .feature(.calendar),
    .client(interface: .dDayStore),
    .client(impl: .dDayStore),
    .client(interface: .photo),
    .client(impl: .photo),
    .client(interface: .localNotification),
    .client(impl: .localNotification),
    .client(interface: .appPreferences),
    .client(impl: .appPreferences),
    .shared(.core),
  ]
)
