import Core
import DesignSystem
import SwiftUI

/// 날짜 칸 하나: 날짜 숫자 + 뒤의 펠트 원(고른 날 강조색, 고르지 않은 오늘 옅은 색) + [음력 보기]면 음력 줄("11.3"·"윤11.3")
/// + 아래 항목 점(폴더 색 펠트 점, 최대 3개). 점 줄은 점이 없어도, 음력 줄은 변환 범위 밖이라 글자가 없어도 같은 높이라
/// 칸 높이가 고르다. 음력 글자는 footnote·글자색 72% 로 종이 위에서 읽히게 하고(caption2·`.secondary` 는 실기기에서 작고 옅었다), 칸 너비에 맞춰
/// 줄어든다(`minimumScaleFactor(0.6)`). 원 지름은 body 기준 `@ScaledMetric`(34pt)이고 칸 너비를 넘지 않게
/// `maxCircleSide` 로 자른다. 점은 장식이라 VoiceOver 가 읽지 않는다 (칸 버튼의 라벨이 날짜·오늘·개수를 말한다). 상태 없음.
struct CalendarDayCell: View {
  let day: CalendarDay
  /// 앞 3개 항목의 점 색.
  let dotColors: [Color]
  let isSelected: Bool
  let isToday: Bool
  /// 원 지름 상한 (칸 너비 − 4).
  let maxCircleSide: CGFloat
  /// 음력 글자. nil 이면 빈 줄 (`showsLunarLine` 일 때만 쓴다).
  let lunarText: String?
  /// 음력 줄을 둘지 ([음력 보기] 켬).
  let showsLunarLine: Bool

  @ScaledMetric(relativeTo: .body) private var circleSide: CGFloat = 34
  @ScaledMetric(relativeTo: .caption2) private var dotSide: CGFloat = 6

  var body: some View {
    let side = max(0, min(self.circleSide, self.maxCircleSide))
    VStack(spacing: 3) {
      Text(String(self.day.day))
        .font(.readable(.body))
        .foregroundStyle(self.numberColor)
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .frame(width: side, height: side)
        .background {
          if let fill = self.circleFill {
            FeltCircle(fill: fill)
          }
        }
      if self.showsLunarLine {
        // 범위 밖 칸도 같은 높이가 되게 빈 글자 대신 공백을 둔다. 정보는 칸 VoiceOver 라벨에 있다.
        Text(self.lunarText ?? " ")
          .font(.readable(.footnote))
          .foregroundStyle(AppColor.text.opacity(0.72))
          .lineLimit(1)
          .minimumScaleFactor(0.6)
          .accessibilityHidden(true)
      }
      HStack(spacing: 2) {
        ForEach(Array(self.dotColors.enumerated()), id: \.offset) { _, color in
          FeltCircle(fill: color)
            .frame(width: self.dotSide, height: self.dotSide)
        }
      }
      .frame(height: self.dotSide)
      .accessibilityHidden(true)
    }
    .frame(maxWidth: .infinity)
    .contentShape(.rect)
  }

  /// 고른 날은 강조색, 고르지 않은 오늘은 옅은 색, 그 밖은 원 없음.
  private var circleFill: Color? {
    if self.isSelected {
      return AppColor.accent
    }
    return self.isToday ? AppColor.subtleOnCard : nil
  }

  private var numberColor: Color {
    if self.isSelected {
      return AppColor.onPastel
    }
    return self.isToday ? AppColor.accentText : AppColor.text
  }
}
