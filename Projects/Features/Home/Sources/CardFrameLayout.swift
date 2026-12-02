import SwiftUI

/// 카드 틀: 받은 너비에서 높이를 `너비 / aspectRatio`(3:2) 와 내용(글자 줄) 높이 중 큰 값으로 두고, 내용을 아래에 붙인다.
/// 기본 글자 크기에서는 3:2 그대로이고, 큰 글자에서 글자 줄이 3:2 보다 높으면 카드가 글자를 따라 길어진다
/// (고정 3:2 에 겹쳐 그리면 넘친 줄이 카드 위로 잘린다).
struct CardFrameLayout: Layout {
  let aspectRatio: CGFloat

  /// 너비가 정해지지 않으면(목록 행에서는 없다) 내용이 원하는 너비를 쓴다.
  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
    guard let content = subviews.first else { return .zero }
    let width = proposal.width ?? content.sizeThatFits(.unspecified).width
    let contentHeight = content.sizeThatFits(ProposedViewSize(width: width, height: nil)).height
    return CGSize(
      width: width,
      height: Self.height(width: width, contentHeight: contentHeight, aspectRatio: self.aspectRatio)
    )
  }

  func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
    guard let content = subviews.first else { return }
    let contentHeight = content.sizeThatFits(ProposedViewSize(width: bounds.width, height: nil)).height
    content.place(
      at: CGPoint(x: bounds.minX, y: bounds.maxY),
      anchor: .bottomLeading,
      proposal: ProposedViewSize(width: bounds.width, height: contentHeight)
    )
  }

  /// 글자 줄 영역(카드 너비 × 글자 줄 높이)이 카드를 거의 다 덮는지: 글자 줄 높이가 비율 높이의 `threshold`(기본 80%) 이상이면
  /// true (카드가 길어진 경우 포함). 그러면 맨 위 제목이 글자 줄 그라데이션의 투명한 위쪽에 놓이므로 카드 전체 그라데이션을 쓴다.
  static func coversMostOfCard(contentSize: CGSize, aspectRatio: CGFloat, threshold: CGFloat = 0.8) -> Bool {
    guard aspectRatio > 0, contentSize.width > 0 else { return false }
    return contentSize.height >= contentSize.width / aspectRatio * threshold
  }

  /// 카드 높이: 비율 높이와 내용 높이 중 큰 값. 비율이 0 이하면 내용 높이.
  static func height(width: CGFloat, contentHeight: CGFloat, aspectRatio: CGFloat) -> CGFloat {
    guard aspectRatio > 0 else { return contentHeight }
    return max(width / aspectRatio, contentHeight)
  }
}
