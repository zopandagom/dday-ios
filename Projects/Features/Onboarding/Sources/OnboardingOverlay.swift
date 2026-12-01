import DesignSystem
import SwiftUI

public extension View {
  /// 첫 실행 안내를 이 화면 위 덮개로 띄운다. model 이 nil 이 되면 투명도로 사라진다(`AppMotion` `.overlay`, 동작 줄이기면 바로).
  /// 덮개가 있는 동안 아래 화면은 VoiceOver 에서 숨긴다. 덮개 내용에는 `appTheme()` 를 붙인다.
  ///
  /// - 첫 body 부터 model 이 있으면 첫 프레임부터 덮개를 그린다 (아래 화면이 먼저 보이지 않는다).
  /// - 애니메이션은 덮개 쪽 안쪽 컨테이너(늘 있음)에 둔다. 아래 화면까지 담은 바깥 ZStack 에 두면
  ///   사라지는 덮개가 형제 뒤로 그려져 바로 사라진다 (iOS 27 시뮬레이터 실행 값).
  /// - 덮개 배경(`OnboardingView` 의 불투명 배경)이 터치를 받아 아래 화면으로 가지 않는다.
  /// - 숨김은 아래 화면 전체(App 에서는 NavigationStack 바깥)에 건다. 덮개 동안 내비게이션 바 버튼·제목까지
  ///   VoiceOver 가 읽는 접근성 요소에서 빠진다 (앱 안 UIAccessibility 덤프, VoiceOver 자체는 시뮬레이터에서 확인하지 못함).
  ///   UI 테스트(XCUI) 트리는 SwiftUI `accessibilityHidden` 을 반영하지 않아 숨긴 요소도 `exists` 다 (iOS 27.0 시뮬레이터 실행 값).
  func onboardingOverlay(_ model: OnboardingModel?) -> some View {
    ZStack {
      self.accessibilityHidden(model != nil)
      ZStack {
        if let model {
          OnboardingView(model: model)
            .appTheme()
            .transition(.opacity)
        }
      }
      .appAnimation(.overlay, value: model != nil)
    }
  }
}
