import DesignSystem
import LocalNotificationInterface
import OnboardingFeature
import SwiftUI

/// ③장(알림)까지 넘긴 모델. 장은 이벤트로 옮긴다.
@MainActor
private func lastPageModel(_ authorization: NotificationAuthorization?) -> OnboardingModel {
  let model = OnboardingModel(notificationAuthorization: authorization, onFinished: { _ in })
  model.skipButtonTapped()
  return model
}

#Preview("① 디데이·사진") {
  @Previewable @State var model = OnboardingModel(notificationAuthorization: nil, onFinished: { _ in })
  OnboardingView(model: model).appTheme()
}

#Preview("② 폴더·약속") {
  @Previewable @State var model = {
    let model = OnboardingModel(notificationAuthorization: nil, onFinished: { _ in })
    model.nextButtonTapped()
    return model
  }()
  OnboardingView(model: model).appTheme()
}

#Preview("③ 미결정 (알림 받기·나중에)") {
  @Previewable @State var model = lastPageModel(.notDetermined)
  OnboardingView(model: model).appTheme()
}

#Preview("③ 허용 (시작하기)") {
  @Previewable @State var model = lastPageModel(.authorized)
  OnboardingView(model: model).appTheme()
}

#Preview("③ 거부 (시작하기)") {
  @Previewable @State var model = lastPageModel(.denied)
  OnboardingView(model: model).appTheme()
}

#Preview("다크 ③ 미결정") {
  @Previewable @State var model = lastPageModel(.notDetermined)
  OnboardingView(model: model)
    .appTheme()
    .preferredColorScheme(.dark)
}

#Preview("동작 줄이기 켬") {
  @Previewable @State var model = OnboardingModel(notificationAuthorization: .notDetermined, onFinished: { _ in })
  OnboardingView(model: model)
    .appTheme()
    .appReduceMotion(true)
}

#Preview("홈 위 덮개") {
  @Previewable @State var model = OnboardingModel(notificationAuthorization: .notDetermined, onFinished: { _ in })
  NavigationStack {
    List {
      Text(verbatim: "샘플 홈 행 1")
      Text(verbatim: "샘플 홈 행 2")
    }
    .navigationTitle(Text(verbatim: "샘플 홈"))
  }
  .appTheme()
  .onboardingOverlay(model)
}

#Preview("큰 글자: ② 폴더·약속") {
  @Previewable @State var model = {
    let model = OnboardingModel(notificationAuthorization: nil, onFinished: { _ in })
    model.nextButtonTapped()
    return model
  }()
  OnboardingView(model: model)
    .appTheme()
    .dynamicTypeSize(.accessibility5)
}

// MARK: - 펠트 도형 (강조 버튼 펠트 캡슐·장 표시 펠트 원)

#Preview("다크 ③ 막힘 전·동작 줄이기 (펠트 버튼·점)") {
  @Previewable @State var model = lastPageModel(.notDetermined)
  OnboardingView(model: model)
    .appTheme()
    .preferredColorScheme(.dark)
    .appReduceMotion(true)
}

#Preview("③ 끝난 뒤 막힘 (펠트 버튼 전체 흐림)") {
  @Previewable @State var model = {
    let model = lastPageModel(.authorized)
    model.startButtonTapped()
    return model
  }()
  OnboardingView(model: model).appTheme()
}
