import Testing
@testable import OnboardingFeature

struct OnboardingPageLayoutTests {
  @Test("기본~기본 최대 글자 크기는 일러스트 280pt·위 여백 48pt 그대로이고 스크롤 막대를 깜빡이지 않는다")
  func regularSizeKeepsLayout() {
    let layout = OnboardingPageLayout(isAccessibilitySize: false)
    #expect(layout.illustrationSide == 280)
    #expect(layout.topPadding == 48)
    #expect(!layout.flashesScrollIndicator)
  }

  @Test("손쉬운 사용 크기(AX1~AX5)는 일러스트 120pt·위 여백 16pt 로 줄이고 스크롤 막대를 깜빡인다")
  func accessibilitySizeShrinksIllustration() {
    let layout = OnboardingPageLayout(isAccessibilitySize: true)
    #expect(layout.illustrationSide == 120)
    #expect(layout.topPadding == 16)
    #expect(layout.flashesScrollIndicator)
  }
}
