import CoreGraphics
import Testing
@testable import CalendarFeature

struct CalendarSwipeTests {
  @Test(
    "가로 50pt 이상이고 세로의 1.5배보다 클 때만 방향 (왼쪽 = 다음 달, 오른쪽 = 이전 달)",
    arguments: [
      (CGSize(width: -49, height: 0), nil),
      (CGSize(width: 49, height: 0), nil),
      (CGSize(width: -50, height: 0), CalendarSwipe.Direction.next),
      (CGSize(width: 50, height: 0), .previous),
      (CGSize(width: -120, height: 10), .next),
      (CGSize(width: 90, height: -20), .previous),
      // 세로 우세(가로가 세로의 1.5배 이하)는 스크롤로 본다.
      (CGSize(width: -60, height: 40), nil),
      (CGSize(width: 60, height: -40), nil),
      (CGSize(width: 61, height: 40), .previous),
      (CGSize(width: 0, height: 200), nil),
      (CGSize.zero, nil),
    ] as [(CGSize, CalendarSwipe.Direction?)]
  )
  func direction(translation: CGSize, expected: CalendarSwipe.Direction?) {
    #expect(CalendarSwipe.direction(translation: translation) == expected)
  }
}
