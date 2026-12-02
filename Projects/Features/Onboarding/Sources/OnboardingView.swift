import DesignSystem
import SwiftUI

/// 첫 실행 안내 (홈 위 덮개의 내용, `onboardingOverlay`). 장(밀어서 넘기기) + 장 표시 점 + 장에 따른 버튼.
/// 루트 `appTheme()` 는 `onboardingOverlay` 가 붙인다(Preview 는 직접).
///
/// - 버튼: ①·② [다음]·[건너뛰기], ③ 권한 nil·미결정 [알림 받기]·[나중에], 정해짐 [시작하기].
///   버튼 영역 높이는 장마다 같게 두어 넘길 때 일러스트가 위아래로 튀지 않는다 ([시작하기] 하나면 아래 칸을 비운다).
/// - 움직임: 글자 버튼은 `.appPressable`, 장 표시 점 색 바뀜은 `appAnimation(.selection)`.
///   장 넘김(밀기·[다음]·[건너뛰기])은 `appAnimation(.page)` 로 미끄러지고 동작 줄이기면 바로 바뀐다. 버튼은 상태만 바꾼다.
///   강조 버튼은 `appProminentButton()` 스타일(펠트 캡슐)이 같은 눌림을 갖고, 끝난 뒤 막히면 흐려진다.
/// - 접근성 식별자(UI 테스트용): `onboarding.page.<1|2|3>`, `onboarding.next`, `onboarding.skip`,
///   `onboarding.notifications`, `onboarding.later`, `onboarding.start`.
public struct OnboardingView: View {
  let model: OnboardingModel

  public init(model: OnboardingModel) {
    self.model = model
  }

  public var body: some View {
    VStack(spacing: 0) {
      TabView(selection: Binding(
        get: { self.model.page },
        set: { self.model.pageChanged($0) }
      )) {
        ForEach(OnboardingPage.allCases, id: \.self) { page in
          OnboardingPageView(page: page, isCurrent: page == self.model.page)
            .tag(page)
        }
      }
      .tabViewStyle(.page(indexDisplayMode: .never))
      .appAnimation(.page, value: self.model.page)

      OnboardingPageIndicator(page: self.model.page)
        .padding(.vertical, 16)

      self.buttons
        .disabled(self.model.isFinished)
        .padding(.horizontal, 24)
        .padding(.bottom, 16)
    }
    .background(AppColor.background.ignoresSafeArea())
  }

  private var buttons: some View {
    VStack(spacing: 12) {
      switch self.model.page {
      case .dDays, .folders:
        self.prominentButton(OnboardingText.next, identifier: "onboarding.next") {
          self.model.nextButtonTapped()
        }
        self.textButton(OnboardingText.skip, identifier: "onboarding.skip") {
          self.model.skipButtonTapped()
        }
      case .notifications where self.model.asksForNotifications:
        self.prominentButton(OnboardingText.allowNotifications, identifier: "onboarding.notifications") {
          self.model.notificationsButtonTapped()
        }
        self.textButton(OnboardingText.later, identifier: "onboarding.later") {
          self.model.laterButtonTapped()
        }
      case .notifications:
        self.prominentButton(OnboardingText.start, identifier: "onboarding.start") {
          self.model.startButtonTapped()
        }
        // 다른 장의 글자 버튼 자리 (높이를 맞추려고 둔 빈 칸).
        self.textButtonLabel(OnboardingText.later)
          .hidden()
          .accessibilityHidden(true)
      }
    }
  }

  private func prominentButton(
    _ title: LocalizedStringResource,
    identifier: String,
    action: @escaping () -> Void
  ) -> some View {
    Button(action: action) {
      Text(title)
        .font(.display(.body))
        .frame(maxWidth: .infinity)
    }
    .controlSize(.large)
    .appProminentButton()
    .accessibilityIdentifier(identifier)
  }

  private func textButton(
    _ title: LocalizedStringResource,
    identifier: String,
    action: @escaping () -> Void
  ) -> some View {
    Button(action: action) {
      self.textButtonLabel(title)
    }
    .buttonStyle(.appPressable)
    .appTextButton()
    .accessibilityIdentifier(identifier)
  }

  private func textButtonLabel(_ title: LocalizedStringResource) -> some View {
    Text(title)
      .font(.display(.body))
      .padding(.vertical, 8)
      .padding(.horizontal, 16)
  }
}

/// 장 표시 점 3개. 모두 같은 크기(8×8)의 펠트 원(`FeltCircle`)이고 색만 바뀐다 (동작 줄이기 켬·끔에서 모양이 같다).
/// 현재 장은 강조색, 나머지는 `AppColor.pageDotInactive` 다.
/// 점은 장식이고 전체를 접근성 문구 하나("전체 3장 중 1장")로 읽는다.
struct OnboardingPageIndicator: View {
  let page: OnboardingPage

  var body: some View {
    HStack(spacing: 8) {
      ForEach(OnboardingPage.allCases, id: \.self) { page in
        FeltCircle(fill: page == self.page ? AppColor.accent : AppColor.pageDotInactive)
          .frame(width: 8, height: 8)
      }
    }
    .appAnimation(.selection, value: self.page)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(Text(OnboardingText.pageIndicator(self.page)))
  }
}
