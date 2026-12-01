import SwiftUI

/// Example 의 '글자 크기' (개발용 문구라 String Catalog 밖). 목록 맨 위에서 고르면 창 루트에 글자 크기 환경을 둔다
/// (시트 안으로는 이어지지 않아 시트 내용에도 따로 건다). 큰 글자에서 펠트 캡슐·원이 글자를 따라 커지는지 기기 설정을 바꾸지 않고 본다.
enum ExampleDynamicTypeSize: String, CaseIterable, Identifiable {
  case system
  case xxxLarge
  case accessibility3
  case accessibility5

  var id: Self { self }

  var title: String {
    switch self {
    case .system: "시스템"
    case .xxxLarge: "기본 최대"
    case .accessibility3: "AX3"
    case .accessibility5: "AX5"
    }
  }

  /// nil 이면 기기 설정을 따른다.
  var value: DynamicTypeSize? {
    switch self {
    case .system: nil
    case .xxxLarge: .xxxLarge
    case .accessibility3: .accessibility3
    case .accessibility5: .accessibility5
    }
  }
}

/// 글자 크기 고르기 섹션.
struct ExampleDynamicTypeSizeSection: View {
  @Binding var selection: ExampleDynamicTypeSize

  var body: some View {
    Section("글자 크기") {
      Picker("글자 크기", selection: self.$selection) {
        ForEach(ExampleDynamicTypeSize.allCases) { option in
          Text(option.title).tag(option)
        }
      }
      .pickerStyle(.segmented)
    }
  }
}

extension View {
  /// 고른 글자 크기가 있을 때만 덮어쓴다 (nil 이면 기기 설정 그대로). 환경만 바꿔서 고를 때 화면 상태(열린 시트·push)가 그대로 남는다.
  func exampleDynamicTypeSize(_ size: DynamicTypeSize?) -> some View {
    self.transformEnvironment(\.dynamicTypeSize) { value in
      if let size {
        value = size
      }
    }
  }
}
