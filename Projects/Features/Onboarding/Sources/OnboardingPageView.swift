import DesignSystem
import SwiftUI

/// 안내 한 장: 일러스트 → 제목 → 설명 (가운데 정렬). ②장은 아래에 약속 두 줄(기기 안에만·무료 광고 없음).
/// 작은 화면·큰 글자에서 잘리지 않게 스크롤된다. 일러스트와 약속 줄 아이콘은 장식이다.
struct OnboardingPageView: View {
  let page: OnboardingPage

  var body: some View {
    ScrollView {
      VStack(spacing: 20) {
        Image(OnboardingAsset.illustration(for: self.page), bundle: .module)
          .resizable()
          .scaledToFit()
          .frame(maxWidth: 280, maxHeight: 280)
          .accessibilityHidden(true)

        Text(OnboardingText.title(self.page))
          .font(.display(.title))
          .accessibilityAddTraits(.isHeader)

        Text(OnboardingText.message(self.page))
          .font(.readable(.body))

        if self.page == .folders {
          VStack(alignment: .leading, spacing: 8) {
            self.promise(OnboardingText.promiseOnDevice, systemImage: "lock.fill")
            self.promise(OnboardingText.promiseFree, systemImage: "heart.fill")
          }
          .padding(.top, 4)
        }
      }
      .multilineTextAlignment(.center)
      .padding(.horizontal, 32)
      .padding(.top, 48)
      .frame(maxWidth: .infinity)
    }
    .scrollBounceBehavior(.basedOnSize)
    .accessibilityIdentifier("onboarding.page.\(self.page.rawValue + 1)")
  }

  private func promise(_ title: LocalizedStringResource, systemImage: String) -> some View {
    Label {
      Text(title)
        .multilineTextAlignment(.leading)
    } icon: {
      Image(systemName: systemImage)
        .foregroundStyle(AppColor.accentText)
        .accessibilityHidden(true)
    }
    .font(.readable(.subheadline))
  }
}
