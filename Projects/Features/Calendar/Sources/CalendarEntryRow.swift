import Core
import DesignSystem
import SwiftUI

/// 고른 날 목록의 항목 한 줄: 폴더 배지(폴더 색 펠트 원 + 아이콘, 미분류는 옅은 원 + 미분류 아이콘) · 제목 · 종류 문구 ·
/// 기념일 표시 아이콘(N주년·100일 단위만, 디데이 날짜는 없음). 글자 크기 상한 없음, 제목은 줄바꿈.
/// VoiceOver 는 감싼 버튼이 제목·종류 문구를 합쳐 읽는다 (배지·표시 아이콘은 장식). 상태 없음.
struct CalendarEntryRow: View {
  let entry: CalendarEntry

  @ScaledMetric(relativeTo: .caption) private var badgeSide: CGFloat = 26
  @ScaledMetric(relativeTo: .body) private var markerSide: CGFloat = 24

  var body: some View {
    HStack(spacing: 12) {
      self.badge
        .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 2) {
        Text(verbatim: self.entry.dDay.title)
          .font(.display(.body))
          .foregroundStyle(AppColor.text)
        Text(CalendarText.kind(self.entry.kind))
          .font(.readable(.subheadline))
          .foregroundStyle(AppColor.accentText)
      }
      .multilineTextAlignment(.leading)
      Spacer(minLength: 0)
      if let marker = self.markerAsset {
        Image(marker, bundle: .module)
          .renderingMode(.original)
          .resizable()
          .scaledToFit()
          .frame(width: self.markerSide, height: self.markerSide)
          .accessibilityHidden(true)
      }
    }
    .contentShape(.rect)
  }

  @ViewBuilder
  private var badge: some View {
    if let folder = self.entry.folder {
      FeltBadge(fill: folder.color.color, side: self.badgeSide) {
        FolderIconImage(folder.icon, size: 15, relativeTo: .caption)
      }
    } else {
      FeltBadge(fill: AppColor.subtleOnCard, side: self.badgeSide, isInnerVisible: false) {
        AppImageIcon(.folderUnfiled, size: 15, relativeTo: .caption)
      }
    }
  }

  /// N주년·100일 단위의 표시 아이콘. 디데이 날짜(목표일·시작일)는 없음.
  private var markerAsset: String? {
    switch self.entry.kind {
    case .target, .start: nil
    case .anniversary: CalendarAsset.anniversaryMarker
    case .daysSince, .dayCount: CalendarAsset.hundredDaysMarker
    }
  }
}
