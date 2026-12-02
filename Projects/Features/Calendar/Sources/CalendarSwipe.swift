import CoreGraphics

/// 월 머리·그리드를 좌우로 민 방향 판단 (순수 함수). 끝났을 때의 이동 거리만 본다.
enum CalendarSwipe {
  enum Direction: Hashable, Sendable {
    /// 오른쪽으로 밀기 → 이전 달.
    case previous
    /// 왼쪽으로 밀기 → 다음 달.
    case next
  }

  /// 가로로 이만큼 이상 밀어야 달을 바꾼다 (pt).
  static let minimumHorizontalDistance: CGFloat = 50
  /// 가로 이동이 세로 이동의 이 배수보다 커야 가로 밀기로 본다 (세로 스크롤과 구분).
  static let dominanceRatio: CGFloat = 1.5

  /// `|dx| >= 50` 이고 `|dx| > |dy| × 1.5` 일 때만 방향, 그 밖은 nil. `dx < 0` 이면 다음 달, `dx > 0` 이면 이전 달.
  static func direction(translation: CGSize) -> Direction? {
    let horizontal = translation.width
    let vertical = translation.height
    guard abs(horizontal) >= self.minimumHorizontalDistance,
          abs(horizontal) > abs(vertical) * self.dominanceRatio else { return nil }
    return horizontal < 0 ? .next : .previous
  }
}
