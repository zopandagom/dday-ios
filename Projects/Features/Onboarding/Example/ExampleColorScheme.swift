import SwiftUI

/// Example 의 화면 모드 (개발용 문구라 String Catalog 밖). 목록 맨 위에서 고르면 창 전체(시트 포함)에 `preferredColorScheme` 로 둔다.
enum ExampleColorScheme: String, CaseIterable, Identifiable {
  case system
  case light
  case dark

  var id: Self { self }

  var title: String {
    switch self {
    case .system: "시스템"
    case .light: "라이트"
    case .dark: "다크"
    }
  }

  /// nil 이면 기기 설정을 따른다.
  var colorScheme: ColorScheme? {
    switch self {
    case .system: nil
    case .light: .light
    case .dark: .dark
    }
  }
}

/// 화면 모드 고르기 섹션.
struct ExampleColorSchemeSection: View {
  @Binding var selection: ExampleColorScheme

  var body: some View {
    Section("화면 모드") {
      Picker("화면 모드", selection: self.$selection) {
        ForEach(ExampleColorScheme.allCases) { scheme in
          Text(scheme.title).tag(scheme)
        }
      }
      .pickerStyle(.segmented)
    }
  }
}
