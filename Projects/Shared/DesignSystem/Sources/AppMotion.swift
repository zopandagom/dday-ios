import SwiftUI

/// 앱 화면의 움직임. 애니메이션은 여기를 거쳐 손쉬운 사용의 '동작 줄이기'를 따른다:
/// 켜져 있으면 크기·위치가 움직이는 효과를 빼고 색·투명도 바뀜만 짧게 남긴다 (목록·장 넘김·덮개 사라짐은 애니메이션 없이 바로).
/// '동작 줄이기' 값은 `appReduceMotion(_:)` 로 덮어쓴 값이 있으면 그것, 없으면 시스템 값이다
/// (시스템 `accessibilityReduceMotion` 은 읽기 전용이라 Example 이 덮어쓸 수 없어 따로 둔다).
public enum AppMotion {
  /// 움직임의 종류.
  public enum Kind: Sendable {
    /// 목록 행 추가·삭제·필터 바뀜.
    case list
    /// 칩·색·아이콘 고르기 (배경색 바뀜과 고른 칸 커짐).
    case selection
    /// 눌림 (버튼을 누르는 동안 작아짐).
    case press
    /// 장 넘김 (첫 실행 안내의 장이 옆으로 미끄러짐). 밀기·버튼 모두.
    case page
    /// 덮개 사라짐 (투명도).
    case overlay
  }

  /// 종류와 '동작 줄이기'에 맞는 애니메이션. 동작 줄이기면 목록·장 넘김·덮개 사라짐은 애니메이션 없이 바로 바뀌고(nil),
  /// 고르기·누름은 짧은 easeInOut 이다.
  /// 목록은 애니메이션이 있으면 곡선과 상관없이 List 가 행을 위아래로 미끄러뜨려서(iOS 27 시뮬레이터 실행 값) 없앤다.
  /// 장 넘김은 애니메이션이 있어야 버튼으로 넘길 때도 장이 미끄러진다(없으면 한 프레임에 바뀜, iOS 27 시뮬레이터 실행 값).
  public static func animation(_ kind: Kind, reduceMotion: Bool) -> Animation? {
    if reduceMotion {
      return switch kind {
      case .list, .page, .overlay: nil
      case .selection, .press: .easeInOut(duration: 0.15)
      }
    }
    return switch kind {
    case .list: .snappy
    case .selection: .spring(duration: 0.3, bounce: 0.4)
    case .press: .spring(duration: 0.2, bounce: 0.3)
    case .page: .easeInOut(duration: 0.35)
    case .overlay: .easeOut(duration: 0.3)
    }
  }

  /// 누르는 동안의 크기 배율. 동작 줄이기면 커지거나 작아지지 않는다.
  public static func pressScale(isPressed: Bool, reduceMotion: Bool) -> CGFloat {
    isPressed && !reduceMotion ? 0.97 : 1
  }

  /// 누르는 동안의 투명도. 동작 줄이기면 크기 대신 투명도로 눌림을 보인다.
  public static func pressOpacity(isPressed: Bool, reduceMotion: Bool) -> Double {
    isPressed && reduceMotion ? 0.6 : 1
  }

  /// 고른 칸의 크기 배율. 동작 줄이기면 커지지 않는다.
  public static func selectionScale(isSelected: Bool, reduceMotion: Bool) -> CGFloat {
    isSelected && !reduceMotion ? 1.1 : 1
  }
}

public extension EnvironmentValues {
  /// '동작 줄이기' 덮어쓰기. nil 이면 시스템 값을 따른다. `appReduceMotion(_:)` 로 둔다.
  @Entry var appReduceMotionOverride: Bool?
}

public extension View {
  /// '동작 줄이기'를 덮어쓴다 (Example·Preview 용). nil 이면 시스템 값을 따른다.
  func appReduceMotion(_ value: Bool?) -> some View {
    self.environment(\.appReduceMotionOverride, value)
  }

  /// `value` 가 바뀔 때 `AppMotion` 애니메이션을 쓴다 (동작 줄이기를 따른다).
  func appAnimation(_ kind: AppMotion.Kind, value: some Equatable) -> some View {
    self.modifier(AppAnimationModifier(kind: kind, value: value))
  }

  /// 고른 칸을 조금 키운다 (동작 줄이기면 그대로). 바뀜 애니메이션은 `appAnimation(.selection, value:)` 로 준다.
  func appSelectionScale(isSelected: Bool) -> some View {
    self.modifier(AppSelectionScaleModifier(isSelected: isSelected))
  }
}

/// 누르는 동안 살짝 작아지는 버튼 모양 (동작 줄이기면 크기 대신 흐려진다, `AppPressEffect`). 라벨은 그대로 그린다.
public struct AppPressableButtonStyle: ButtonStyle {
  public init() {}

  public func makeBody(configuration: Configuration) -> some View {
    AppPressableLabel(configuration: configuration)
  }
}

public extension ButtonStyle where Self == AppPressableButtonStyle {
  /// 누르는 동안 살짝 작아지는 버튼 (`AppPressableButtonStyle`).
  static var appPressable: AppPressableButtonStyle { AppPressableButtonStyle() }
}

/// 환경의 '동작 줄이기' (덮어쓴 값 → 시스템 값).
struct AppReduceMotionReader: DynamicProperty {
  @Environment(\.accessibilityReduceMotion) private var system
  @Environment(\.appReduceMotionOverride) private var override

  var isOn: Bool { self.override ?? self.system }
}

private struct AppPressableLabel: View {
  let configuration: ButtonStyleConfiguration

  var body: some View {
    self.configuration.label
      .contentShape(Rectangle())
      .modifier(AppPressEffect(isPressed: self.configuration.isPressed))
  }
}

/// 눌림 효과: 누르는 동안 살짝 작아지고(동작 줄이기면 크기 대신 흐려짐) `AppMotion` 의 누름 애니메이션으로 바뀐다.
/// `.appPressable` 과 강조 버튼(`AppProminentButtonStyle`)이 같이 쓴다.
struct AppPressEffect: ViewModifier {
  let isPressed: Bool
  private let reduceMotion = AppReduceMotionReader()

  func body(content: Content) -> some View {
    let reduceMotion = self.reduceMotion.isOn
    content
      .scaleEffect(AppMotion.pressScale(isPressed: self.isPressed, reduceMotion: reduceMotion))
      .opacity(AppMotion.pressOpacity(isPressed: self.isPressed, reduceMotion: reduceMotion))
      .animation(AppMotion.animation(.press, reduceMotion: reduceMotion), value: self.isPressed)
  }
}

private struct AppAnimationModifier<Value: Equatable>: ViewModifier {
  let kind: AppMotion.Kind
  let value: Value
  private let reduceMotion = AppReduceMotionReader()

  func body(content: Content) -> some View {
    content.animation(AppMotion.animation(self.kind, reduceMotion: self.reduceMotion.isOn), value: self.value)
  }
}

private struct AppSelectionScaleModifier: ViewModifier {
  let isSelected: Bool
  private let reduceMotion = AppReduceMotionReader()

  func body(content: Content) -> some View {
    content.scaleEffect(AppMotion.selectionScale(isSelected: self.isSelected, reduceMotion: self.reduceMotion.isOn))
  }
}
