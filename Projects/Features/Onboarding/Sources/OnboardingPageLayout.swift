import CoreGraphics

/// 안내 한 장의 크기 값. 손쉬운 사용 크기(AX1~AX5)에서는 일러스트·위 여백을 줄여 제목·본문 자리를 늘리고
/// 현재 장이 될 때 스크롤 막대를 깜빡인다 (AX5 영어 ③장 본문은 일러스트가 없어도 장 영역보다 길어 스크롤이 꼭 필요하다).
/// 그보다 작은 크기는 280pt·48pt 그대로다.
struct OnboardingPageLayout: Equatable {
  /// 일러스트 한 변의 최대 길이(pt).
  let illustrationSide: CGFloat
  /// 장 내용 위 여백(pt).
  let topPadding: CGFloat
  /// 현재 장이 될 때 스크롤 막대를 깜빡인다.
  let flashesScrollIndicator: Bool

  init(isAccessibilitySize: Bool) {
    if isAccessibilitySize {
      self.illustrationSide = 120
      self.topPadding = 16
      self.flashesScrollIndicator = true
    } else {
      self.illustrationSide = 280
      self.topPadding = 48
      self.flashesScrollIndicator = false
    }
  }
}
