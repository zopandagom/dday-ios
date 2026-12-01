import CoreGraphics
import SwiftUI
import Testing
@testable import DesignSystem

struct FeltShapeTests {
  /// 캡슐 에셋 크기 (pt, 3x 735×270 px).
  private static let imageSize = CGSize(width: 245, height: 90)

  @Test("캡슐 양 끝은 높이/2 반원이고 이미지를 높이에 맞춰 그린다 (34×120)")
  func capsuleEnds() {
    let layout = FeltCapsuleLayout(imageSize: Self.imageSize, size: CGSize(width: 120, height: 34))
    #expect(layout.leadingClip == CGRect(x: 0, y: 0, width: 17, height: 34))
    #expect(layout.trailingClip == CGRect(x: 103, y: 0, width: 17, height: 34))
    #expect(layout.leadingDraw.height == 34)
    #expect(layout.trailingDraw.height == 34)
    #expect(layout.middleDraw.height == 34)
    #expect(abs(layout.leadingDraw.width - 245 * 34 / 90) < 0.0001)
    #expect(abs(layout.trailingDraw.maxX - 120) < 0.0001)
  }

  @Test("큰 캡슐도 양 끝은 높이/2 (85×354)")
  func capsuleLargeEnds() {
    let layout = FeltCapsuleLayout(imageSize: Self.imageSize, size: CGSize(width: 354, height: 85))
    #expect(layout.leadingClip.width == 42.5)
    #expect(layout.trailingClip.width == 42.5)
    #expect(layout.trailingClip.minX == 354 - 42.5)
  }

  @Test("너비가 높이보다 작으면 양 끝은 너비/2 이고 가운데는 겹침(2pt)만 남는다 (34×20)")
  func capsuleNarrow() {
    let layout = FeltCapsuleLayout(imageSize: Self.imageSize, size: CGSize(width: 20, height: 34))
    #expect(layout.leadingClip.width == 10)
    #expect(layout.trailingClip.width == 10)
    #expect(layout.middleClip == CGRect(x: 9, y: 0, width: 2, height: 34))
  }

  @Test("가운데 조각은 원본 직선 구간 [h/2, w − h/2] 을 [끝, 너비 − 끝] 에 놓고 양 끝으로 1pt 겹친다", arguments: [
    CGSize(width: 120, height: 34),
    CGSize(width: 354, height: 85),
    CGSize(width: 60, height: 34),
    CGSize(width: 354, height: 124),
  ])
  func capsuleMiddle(size: CGSize) {
    let layout = FeltCapsuleLayout(imageSize: Self.imageSize, size: size)
    let cap = size.height / 2
    let capSource = Self.imageSize.height / 2
    let stretch = layout.middleDraw.width / Self.imageSize.width
    #expect(abs(layout.middleDraw.minX + capSource * stretch - cap) < 0.0001)
    #expect(abs(layout.middleDraw.minX + (Self.imageSize.width - capSource) * stretch - (size.width - cap)) < 0.0001)
    #expect(layout.middleClip.minX == cap - 1)
    #expect(abs(layout.middleClip.maxX - (size.width - cap + 1)) < 0.0001)
  }

  @Test("크기나 이미지 높이가 0 이면 그리지 않는다 (모두 .zero)", arguments: [
    (CGSize(width: 245, height: 90), CGSize.zero),
    (CGSize(width: 245, height: 90), CGSize(width: 100, height: 0)),
    (CGSize(width: 245, height: 0), CGSize(width: 100, height: 34)),
  ])
  func capsuleZero(imageSize: CGSize, size: CGSize) {
    let layout = FeltCapsuleLayout(imageSize: imageSize, size: size)
    for (clip, draw) in layout.pieces {
      #expect(clip == .zero)
      #expect(draw == .zero)
    }
  }

  @Test("강조 버튼 여백은 .large 이상이면 가로 20·세로 14", arguments: [ControlSize.large, .extraLarge])
  func prominentPaddingLarge(controlSize: ControlSize) {
    #expect(AppProminentButtonStyle.padding(for: controlSize) == EdgeInsets(
      top: 14,
      leading: 20,
      bottom: 14,
      trailing: 20
    ))
  }

  @Test("강조 버튼 여백은 .regular 이하면 가로 16·세로 8", arguments: [ControlSize.regular, .small, .mini])
  func prominentPaddingRegular(controlSize: ControlSize) {
    #expect(AppProminentButtonStyle.padding(for: controlSize) == EdgeInsets(
      top: 8,
      leading: 16,
      bottom: 8,
      trailing: 16
    ))
  }

  @Test("배지 안쪽 원은 바깥 지름의 0.77 이다")
  func badgeInnerRatio() {
    #expect(FeltBadge<EmptyView>.innerRatio == 0.77)
  }
}
