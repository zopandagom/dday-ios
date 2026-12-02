import CoreGraphics
import Testing
@testable import HomeFeature

/// 카드 높이: 3:2 와 글자 줄 높이 중 큰 값.
struct CardFrameLayoutTests {
  @Test("글자 줄이 3:2 안에 들어가면 3:2 높이 그대로")
  func keepsAspectRatio() {
    #expect(CardFrameLayout.height(width: 360, contentHeight: 120, aspectRatio: 1.5) == 240)
  }

  @Test("글자 줄이 3:2 보다 높으면 글자 줄 높이로 길어진다")
  func growsWithContent() {
    #expect(CardFrameLayout.height(width: 360, contentHeight: 410, aspectRatio: 1.5) == 410)
  }

  @Test("비율이 0 이하면 글자 줄 높이")
  func invalidAspectRatio() {
    #expect(CardFrameLayout.height(width: 360, contentHeight: 100, aspectRatio: 0) == 100)
  }
}
