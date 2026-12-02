import CoreGraphics

/// 폴더 폼 색·아이콘 격자 배치 (순수 계산). 큰 글자에서 아이콘 칸이 커지면 한 줄에 들어가는 만큼만 열을 둔다.
enum FolderFormLayout {
  /// 아이콘 칸 사이 가로 간격 (pt). 기본 크기(칸 44pt)에서 6열이 들어가게 8 이다. 고른 칸 1.1배는 양옆 2.2pt 씩이라 이 안에 든다.
  static let iconSpacing: CGFloat = 8
  /// 아이콘 격자 최대 열 수 (기본 크기).
  static let maxIconColumns = 6
  /// 색 격자 열 수 (고정). 색 원 40pt × 5 + 간격 8 × 4 = 232pt 라 가장 좁은 화면(320pt 기기의 폼 행)에도 들어간다.
  static let colorColumns = 5

  /// 너비에 들어가는 열 수 = min(6, max(1, floor((width + 간격) / (칸 + 간격)))). 너비를 재기 전(0 이하)이면 6.
  static func iconColumnCount(width: CGFloat, cellSide: CGFloat) -> Int {
    guard width > 0 else { return self.maxIconColumns }
    let fitting = Int(((width + self.iconSpacing) / (cellSide + self.iconSpacing)).rounded(.down))
    return min(self.maxIconColumns, max(1, fitting))
  }
}
