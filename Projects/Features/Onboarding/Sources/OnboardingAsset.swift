/// Onboarding 의 에셋 이름 (`Sources/Assets.xcassets`). 이름은 여기 한 곳에만 쓴다.
/// 투명 배경 PNG (라이트·다크 공용).
enum OnboardingAsset {
  /// 장마다의 일러스트.
  static func illustration(for page: OnboardingPage) -> String {
    switch page {
    case .dDays: "OnboardingDDays"
    case .folders: "OnboardingFolders"
    case .notifications: "OnboardingNotifications"
    }
  }
}
