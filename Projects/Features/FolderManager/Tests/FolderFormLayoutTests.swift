import CoreGraphics
import Testing
@testable import FolderManagerFeature

struct FolderFormLayoutTests {
  @Test(
    "아이콘 격자 열 수는 너비에 들어가는 칸 수이고 1~6 이다",
    arguments: [
      (width: CGFloat(322), cellSide: CGFloat(44), expected: 6),
      (width: 330, cellSide: 44, expected: 6),
      (width: 330, cellSide: 56.3, expected: 5),
      (width: 330, cellSide: 114.4, expected: 2),
      (width: 100, cellSide: 200, expected: 1),
    ]
  )
  func iconColumnCount(width: CGFloat, cellSide: CGFloat, expected: Int) {
    #expect(FolderFormLayout.iconColumnCount(width: width, cellSide: cellSide) == expected)
  }

  @Test("너비를 재기 전(0)이면 기본 6열이다")
  func iconColumnCountBeforeMeasure() {
    #expect(FolderFormLayout.iconColumnCount(width: 0, cellSide: 44) == FolderFormLayout.maxIconColumns)
    #expect(FolderFormLayout.maxIconColumns == 6)
  }
}
