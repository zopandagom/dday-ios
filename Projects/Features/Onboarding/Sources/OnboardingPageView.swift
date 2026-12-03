import DesignSystem
import SwiftUI

/// 안내 한 장: 일러스트 → 제목 → 설명 (가운데 정렬). ②장은 아래에 약속 두 줄(기기 안에만(직접 공유한 링크만 밖으로)·무료 광고 없음).
/// 작은 화면·큰 글자에서 잘리지 않게 스크롤된다. 일러스트와 약속 줄 아이콘은 장식이다.
/// 손쉬운 사용 크기(AX1~AX5)에서는 일러스트·위 여백을 줄이고(`OnboardingPageLayout`) 현재 장이 되고 0.5초 뒤
/// 스크롤 막대를 한 번 깜빡여, 장 영역 아래로 이어지는 본문을 내려 볼 수 있음을 알린다. 그보다 작은 크기는 그대로다.
/// 깜빡임은 `onAppear` 가 아니라 현재 장 여부에 묶고(`TabView` 가 옆 장을 미리 그리면 화면 밖에서 끝나므로) 조금 늦춘다
/// (`scrollIndicatorsFlash(onAppear:)`·현재 장이 된 순간의 trigger 는 iOS 27.0 시뮬레이터에서 막대가 보이지 않았다).
struct OnboardingPageView: View {
  let page: OnboardingPage
  /// 지금 보이는 장 (`OnboardingModel.page`).
  let isCurrent: Bool
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  /// 스크롤 막대 깜빡임 트리거. 화면 표시용 일시 상태라 View 에 둔다.
  @State private var indicatorFlashCount = 0

  private var layout: OnboardingPageLayout {
    OnboardingPageLayout(isAccessibilitySize: self.dynamicTypeSize.isAccessibilitySize)
  }

  var body: some View {
    ScrollView {
      VStack(spacing: 20) {
        Image(OnboardingAsset.illustration(for: self.page), bundle: .module)
          .resizable()
          .scaledToFit()
          .frame(maxWidth: self.layout.illustrationSide, maxHeight: self.layout.illustrationSide)
          .accessibilityHidden(true)

        Text(OnboardingText.title(self.page))
          .font(.display(.title))
          .accessibilityAddTraits(.isHeader)

        Text(OnboardingText.message(self.page))
          .font(.readable(.body))

        if self.page == .folders {
          VStack(alignment: .leading, spacing: 8) {
            self.promise(OnboardingText.promiseOnDevice, image: .lock)
            self.promise(OnboardingText.promiseFree, image: .heart)
          }
          .padding(.top, 4)
        }
      }
      .multilineTextAlignment(.center)
      .padding(.horizontal, 32)
      .padding(.top, self.layout.topPadding)
      .frame(maxWidth: .infinity)
    }
    .scrollBounceBehavior(.basedOnSize)
    .scrollIndicatorsFlash(trigger: self.indicatorFlashCount)
    .task(id: self.flashesIndicator) {
      guard self.flashesIndicator else { return }
      // 0.5초 안에 다른 장으로 넘기면(취소) 깜빡이지 않는다.
      guard await (try? Task.sleep(for: .milliseconds(500))) != nil else { return }
      self.indicatorFlashCount += 1
    }
    .accessibilityIdentifier("onboarding.page.\(self.page.rawValue + 1)")
  }

  /// 큰 글자에서 현재 장이면 스크롤 막대를 깜빡인다 (처음 장은 나타날 때, 나머지는 현재 장이 될 때). 기본 크기에서는 늘 false 라 깜빡이지 않는다.
  private var flashesIndicator: Bool {
    self.layout.flashesScrollIndicator && self.isCurrent
  }

  private func promise(_ title: LocalizedStringResource, image: AppImage) -> some View {
    Label {
      Text(title)
        .multilineTextAlignment(.leading)
    } icon: {
      AppImageIcon(image, size: 20, relativeTo: .subheadline)
    }
    .font(.readable(.subheadline))
  }
}
