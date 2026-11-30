import DesignSystem
import SwiftUI

/// Example 의 '동작 줄이기' (개발용 문구라 String Catalog 밖). 목록 맨 위에서 고르면 창 전체(시트 포함)에
/// `appReduceMotion(_:)` 로 둔다. 시스템 `accessibilityReduceMotion` 은 읽기 전용이라 DesignSystem 의 덮어쓰기 값을 쓴다.
enum ExampleReduceMotion: String, CaseIterable, Identifiable {
  case system
  case enabled
  case disabled

  var id: Self { self }

  var title: String {
    switch self {
    case .system: "시스템"
    case .enabled: "켬"
    case .disabled: "끔"
    }
  }

  /// nil 이면 기기 설정을 따른다.
  var value: Bool? {
    switch self {
    case .system: nil
    case .enabled: true
    case .disabled: false
    }
  }
}

/// 동작 줄이기 고르기 섹션.
struct ExampleReduceMotionSection: View {
  @Binding var selection: ExampleReduceMotion

  var body: some View {
    Section("동작 줄이기") {
      Picker("동작 줄이기", selection: self.$selection) {
        ForEach(ExampleReduceMotion.allCases) { option in
          Text(option.title).tag(option)
        }
      }
      .pickerStyle(.segmented)
    }
  }
}
