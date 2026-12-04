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
  // App Group entitlement·Info.plist 키는 템플릿(`Project.app`)이 `Env.appGroupID` 에서 늘 더한다.
  entitlements: ["com.apple.developer.associated-domains": ["applinks:zopandagom.github.io"]],
  dependencies: [
    .feature(.home),
    .feature(.dDayEditor),
    .feature(.folderManager),
    .feature(.reminder),
    .feature(.onboarding),
    .feature(.calendar),
    // DEBUG 스토어 스크린샷의 위젯 장면만 쓴다 (`Sources/Screenshots/ScreenshotWidgetBoard.swift`, docs/PRODUCT.md §2
    // "스토어 문구·스크린샷"). Release 코드는 import 하지 않는다.
    .feature(.widget),
    .client(interface: .dDayStore),
    .client(impl: .dDayStore),
    .client(interface: .photo),
    .client(impl: .photo),
    .client(interface: .localNotification),
    .client(impl: .localNotification),
    .client(interface: .appPreferences),
    .client(impl: .appPreferences),
    .shared(.core),
  ],
  // 홈 화면·잠금 화면 위젯 확장 (두 번째 조립 지점, docs/PRODUCT.md §2 "위젯"). 저장소는 읽기 전용 입구로만 연다.
  widgetDependencies: [
    .feature(.widget),
    .client(interface: .dDayStore),
    .client(impl: .dDayStore),
    // 달력 위젯이 넘겨 둔 달은 확장 자기 UserDefaults (`WidgetStore.calendarMonthStore`, App Group suite 아님).
    .client(interface: .appPreferences),
    .client(impl: .appPreferences),
    .shared(.core),
    .shared(.designSystem),
  ]
)
