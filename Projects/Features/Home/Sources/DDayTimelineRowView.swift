import Core
import DesignSystem
import SwiftUI

/// 기념일 목록 화면(`DDayTimelineView`)의 한 행 (상태 없음, 탭 동작 없음).
/// 왼쪽에 종류(주아)와 양력 날짜·짧은 요일, 오른쪽에 오늘 기준 D-n / D+n, 오늘이면 Butter 펠트 캡슐 "오늘" 배지.
/// 오늘만 있는 행(기념일이 아닌 오늘)은 종류 줄 없이 날짜만 보인다.
/// 지난 행은 흐린 글자다. 큰 글자(AX1~AX5)면 오른쪽을 왼쪽 아래로 쌓고, 글자는 줄바꿈만 한다(말줄임·축소 없음).
/// VoiceOver 는 행 하나를 한 문장(`HomeText.timelineAccessibilityLabel`)으로 읽는다.
struct DDayTimelineRowView: View {
  let row: DDayTimelineRow
  let countingStyle: CountingStyle
  @Environment(\.locale) private var locale
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize

  var body: some View {
    self.layout {
      VStack(alignment: .leading, spacing: 2) {
        if let mark = self.row.mark {
          Text(HomeText.timelineKind(mark, countingStyle: self.countingStyle))
            .font(.display(.body))
            .foregroundStyle(self.isPast ? AnyShapeStyle(.secondary) : AnyShapeStyle(AppColor.accentText))
          Text(verbatim: HomeText.timelineDate(self.row.day, locale: self.locale))
            .font(.readable(.subheadline))
            .foregroundStyle(.secondary)
        } else {
          Text(verbatim: HomeText.timelineDate(self.row.day, locale: self.locale))
            .font(.readable(.body))
            .foregroundStyle(AppColor.text)
        }
      }
      .fixedSize(horizontal: false, vertical: true)
      if !self.isStacked {
        Spacer(minLength: 8)
      }
      self.trailing
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(Text(verbatim: HomeText.timelineAccessibilityLabel(
      self.row,
      countingStyle: self.countingStyle,
      locale: self.locale
    )))
  }

  @ViewBuilder
  private var trailing: some View {
    if self.row.isToday {
      // 당일 배지 색(Butter, PRODUCT §2 팔레트)의 펠트 캡슐. 여백은 폴더 칩과 같다.
      Text(HomeText.timelineToday)
        .font(.display(.subheadline))
        .foregroundStyle(AppColor.onPastel)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(FeltCapsule(fill: FolderColor.butter.color))
    } else {
      Text(HomeText.timelineRelative(self.row.daysFromToday))
        .font(.display(.body))
        .foregroundStyle(self.isPast ? AnyShapeStyle(.secondary) : AnyShapeStyle(AppColor.text))
    }
  }

  private var isPast: Bool {
    self.row.daysFromToday < 0
  }

  /// 손쉬운 사용 크기(AX1~AX5)면 상세 헤더처럼 오른쪽을 왼쪽 아래로 쌓는다.
  private var isStacked: Bool {
    self.dynamicTypeSize.isAccessibilitySize
  }

  private var layout: AnyLayout {
    self.isStacked
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
      : AnyLayout(HStackLayout(alignment: .center, spacing: 12))
  }
}
