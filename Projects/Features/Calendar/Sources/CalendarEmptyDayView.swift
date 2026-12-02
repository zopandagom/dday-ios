import DesignSystem
import SwiftUI

/// 고른 날에 항목이 없을 때: 펠트 일러스트(96pt 고정, 장식) + 제목 + 안내 문구. 상태 없음.
struct CalendarEmptyDayView: View {
  var body: some View {
    ContentUnavailableView {
      Label {
        Text(CalendarText.emptyTitle)
          .font(.display(.title3))
      } icon: {
        Image(CalendarAsset.emptyDay, bundle: .module)
          .renderingMode(.original)
          .resizable()
          .scaledToFit()
          .frame(width: 96, height: 96)
          .accessibilityHidden(true)
      }
    } description: {
      Text(CalendarText.emptyMessage)
        .font(.readable(.body))
    }
  }
}
