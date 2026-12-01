import SwiftUI
import Testing
@testable import DesignSystem

struct AppMotionTests {
  @Test("동작 줄이기면 누름·고름에 크기 변화가 없다")
  func reduceMotionKeepsScale() {
    #expect(AppMotion.pressScale(isPressed: true, reduceMotion: true) == 1)
    #expect(AppMotion.selectionScale(isSelected: true, reduceMotion: true) == 1)
  }

  @Test("동작 줄이기가 꺼져 있으면 누르면 작아지고 고르면 커진다")
  func scalesWithoutReduceMotion() {
    #expect(AppMotion.pressScale(isPressed: true, reduceMotion: false) < 1)
    #expect(AppMotion.pressScale(isPressed: false, reduceMotion: false) == 1)
    #expect(AppMotion.selectionScale(isSelected: true, reduceMotion: false) > 1)
    #expect(AppMotion.selectionScale(isSelected: false, reduceMotion: false) == 1)
  }

  @Test("눌림 투명도는 동작 줄이기에서만 바뀐다")
  func pressOpacity() {
    #expect(AppMotion.pressOpacity(isPressed: true, reduceMotion: true) < 1)
    #expect(AppMotion.pressOpacity(isPressed: true, reduceMotion: false) == 1)
    #expect(AppMotion.pressOpacity(isPressed: false, reduceMotion: true) == 1)
  }

  @Test("동작 줄이기면 목록·장 넘김·덮개는 애니메이션이 없고 고름·누름은 짧은 easeInOut 이다")
  func reduceMotionAnimation() {
    #expect(AppMotion.animation(.list, reduceMotion: true) == nil)
    #expect(AppMotion.animation(.page, reduceMotion: true) == nil)
    #expect(AppMotion.animation(.overlay, reduceMotion: true) == nil)
    #expect(AppMotion.animation(.selection, reduceMotion: true) == .easeInOut(duration: 0.15))
    #expect(AppMotion.animation(.press, reduceMotion: true) == .easeInOut(duration: 0.15))
  }

  @Test("동작 줄이기가 꺼져 있으면 모든 종류에 애니메이션이 있다", arguments: [AppMotion.Kind.list, .selection, .press, .page, .overlay])
  func animationWithoutReduceMotion(kind: AppMotion.Kind) {
    #expect(AppMotion.animation(kind, reduceMotion: false) != nil)
  }
}
