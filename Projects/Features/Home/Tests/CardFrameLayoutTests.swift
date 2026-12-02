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

  @Test("글자 줄이 3:2 높이의 80% 이상이면 카드를 거의 다 덮는다 (길어진 카드 포함)")
  func coversMostOfCard() {
    // 너비 360 → 3:2 높이 240, 80% = 192
    #expect(CardFrameLayout.coversMostOfCard(contentSize: CGSize(width: 360, height: 120), aspectRatio: 1.5) == false)
    #expect(CardFrameLayout.coversMostOfCard(contentSize: CGSize(width: 360, height: 191), aspectRatio: 1.5) == false)
    #expect(CardFrameLayout.coversMostOfCard(contentSize: CGSize(width: 360, height: 192), aspectRatio: 1.5) == true)
    #expect(CardFrameLayout.coversMostOfCard(contentSize: CGSize(width: 360, height: 410), aspectRatio: 1.5) == true)
  }

  @Test("비율이나 너비가 0 이하면 덮지 않는다고 본다")
  func coversMostOfCardInvalid() {
    #expect(CardFrameLayout.coversMostOfCard(contentSize: CGSize(width: 360, height: 400), aspectRatio: 0) == false)
    #expect(CardFrameLayout.coversMostOfCard(contentSize: CGSize(width: 0, height: 400), aspectRatio: 1.5) == false)
  }
}
