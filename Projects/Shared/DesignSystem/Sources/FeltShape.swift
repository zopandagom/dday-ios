import SwiftUI

/// 흰 펠트 원(`AppImage.Felt.circle`)을 `fill` 로 칠한 장식. 색은 `colorMultiply` 로 곱해 펠트 질감을 남긴다
/// (sRGB 값 곱이라 칠한 색 = 팔레트 색 × 펠트 밝기). 크기는 부르는 쪽 frame 으로 정한다. VoiceOver 가 읽지 않는다. 상태 없음.
public struct FeltCircle: View {
  private let fill: Color

  public init(fill: Color) {
    self.fill = fill
  }

  public var body: some View {
    AppImage.Felt.circle.image
      .colorMultiply(self.fill)
      .accessibilityHidden(true)
  }
}

/// 흰 펠트 캡슐(`AppImage.Felt.capsule`)을 `fill` 로 칠한 장식. 주어진 크기에 높이 비례 세 조각(`FeltCapsuleLayout`)으로
/// 그려 양 끝은 늘 높이/2 반원이고 가운데 직선 구간만 가로로 늘거나 준다. 칩·강조 버튼의 `background` 로 쓴다.
/// VoiceOver 가 읽지 않는다. 상태 없음.
public struct FeltCapsule: View {
  private let fill: Color

  public init(fill: Color) {
    self.fill = fill
  }

  public var body: some View {
    Canvas { context, size in
      let image = context.resolve(AppImage.Felt.capsule.baseImage)
      let layout = FeltCapsuleLayout(imageSize: image.size, size: size)
      // 가운데 → 왼쪽 끝 → 오른쪽 끝. 가운데 clip 이 양 끝으로 1pt 겹쳐 이음매가 생기지 않는다.
      for (clip, draw) in layout.pieces where !clip.isEmpty && !draw.isEmpty {
        var piece = context
        piece.clip(to: Path(clip))
        piece.draw(image, in: draw)
      }
    }
    .colorMultiply(self.fill)
    .accessibilityHidden(true)
  }
}

/// 펠트 캡슐 세 조각 배치 (순수 계산). 이미지를 높이에 맞춰 k = 높이 / 이미지 높이 배로 그리고,
/// 양 끝은 반원(이미지 높이/2 × k, 너비가 모자라면 너비/2)만 잘라 보이고, 가운데 직선 구간은 남는 너비로 가로만 늘이거나 줄인다.
struct FeltCapsuleLayout: Equatable {
  let leadingClip: CGRect
  let leadingDraw: CGRect
  let middleClip: CGRect
  let middleDraw: CGRect
  let trailingClip: CGRect
  let trailingDraw: CGRect

  /// - Parameters:
  ///   - imageSize: 캡슐 이미지 크기 (pt).
  ///   - size: 그릴 크기 (pt). 너비나 높이가 0 이거나 이미지 높이가 0 이면 모든 사각형이 `.zero` 다 (그리지 않음).
  init(imageSize: CGSize, size: CGSize) {
    guard imageSize.width > 0, imageSize.height > 0, size.width > 0, size.height > 0 else {
      self.leadingClip = .zero
      self.leadingDraw = .zero
      self.middleClip = .zero
      self.middleDraw = .zero
      self.trailingClip = .zero
      self.trailingDraw = .zero
      return
    }
    let width = size.width
    let height = size.height
    let scale = height / imageSize.height
    let cap = min(imageSize.height / 2 * scale, width / 2)
    let capSource = cap / scale
    let middleWidth = max(0, width - 2 * cap)
    let sourceMiddle = imageSize.width - 2 * capSource
    let stretch = sourceMiddle > 0 ? middleWidth / sourceMiddle : 0
    let scaledWidth = imageSize.width * scale

    self.leadingClip = CGRect(x: 0, y: 0, width: cap, height: height)
    self.leadingDraw = CGRect(x: 0, y: 0, width: scaledWidth, height: height)
    self.trailingClip = CGRect(x: width - cap, y: 0, width: cap, height: height)
    self.trailingDraw = CGRect(x: width - scaledWidth, y: 0, width: scaledWidth, height: height)
    self.middleClip = CGRect(x: cap - 1, y: 0, width: middleWidth + 2, height: height)
    self.middleDraw = CGRect(x: cap - capSource * stretch, y: 0, width: imageSize.width * stretch, height: height)
  }

  /// 그리는 순서대로의 (clip, draw) 쌍: 가운데 → 왼쪽 끝 → 오른쪽 끝.
  var pieces: [(clip: CGRect, draw: CGRect)] {
    [
      (self.middleClip, self.middleDraw),
      (self.leadingClip, self.leadingDraw),
      (self.trailingClip, self.trailingDraw),
    ]
  }
}

/// 색 원 위에 아이콘·체크를 올리는 배지: `fill` 펠트 원 + 안쪽 카드색(`AppColor.card`) 펠트 원 + 내용(가운데).
/// 같은 계열 색 위 아이콘이 묻히지 않게 아이콘 바로 아래는 카드색이고 색은 테두리로 보인다.
/// 바깥 원은 늘 그리고 안쪽 원만 overlay 로 켜고 끄므로, 고름이 바뀌어도 같은 View 라 바깥 원 크기·색 애니메이션이 이어진다.
/// VoiceOver 는 내용만 본다(펠트 원은 장식). 상태 없음.
public struct FeltBadge<Content: View>: View {
  /// 안쪽 원 지름 / 바깥 원 지름.
  public static var innerRatio: CGFloat { 0.77 }

  private let fill: Color
  private let side: CGFloat
  private let isInnerVisible: Bool
  private let content: Content

  /// - Parameters:
  ///   - fill: 바깥 원 색.
  ///   - side: 바깥 원 지름 (pt). 큰 글자를 따르려면 부르는 쪽이 `@ScaledMetric` 값을 넘긴다.
  ///   - isInnerVisible: 안쪽 카드색 원을 그릴지. 회색처럼 아이콘과 겹치지 않는 색이면 꺼서 통 원으로 둔다.
  public init(fill: Color, side: CGFloat, isInnerVisible: Bool = true, @ViewBuilder content: () -> Content) {
    self.fill = fill
    self.side = side
    self.isInnerVisible = isInnerVisible
    self.content = content()
  }

  public var body: some View {
    let innerSide = self.side * Self.innerRatio
    FeltCircle(fill: self.fill)
      .frame(width: self.side, height: self.side)
      .overlay {
        if self.isInnerVisible {
          FeltCircle(fill: AppColor.card)
            .frame(width: innerSide, height: innerSide)
        }
      }
      .overlay {
        self.content
      }
  }
}
