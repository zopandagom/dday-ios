import LocalNotificationInterface
import SwiftUI

/// Example 의 알림 권한 흉내 (개발용 문구라 String Catalog 밖). App 은 시작 회차가 권한을 읽어 안내 모델에 넘기는데,
/// "읽기 전 → 1초 뒤" 는 그 읽기가 늦게 오는 경우(③장 버튼이 바뀌는지)를 흉내 낸다.
enum ExampleAuthorization: String, CaseIterable, Identifiable {
  case unreadThenNotDetermined
  case unreadThenAuthorized
  case notDetermined
  case authorized
  case denied

  var id: Self { self }

  var title: String {
    switch self {
    case .unreadThenNotDetermined: "읽기 전 → 1초 뒤 미결정"
    case .unreadThenAuthorized: "읽기 전 → 1초 뒤 허용"
    case .notDetermined: "미결정"
    case .authorized: "허용"
    case .denied: "거부"
    }
  }

  /// 안내를 띄울 때 모델에 넘기는 값. nil = 아직 읽기 전.
  var initial: NotificationAuthorization? {
    switch self {
    case .unreadThenNotDetermined, .unreadThenAuthorized: nil
    case .notDetermined: .notDetermined
    case .authorized: .authorized
    case .denied: .denied
    }
  }

  /// 1초 뒤 넘기는 값 (읽기 전 경우만).
  var later: NotificationAuthorization? {
    switch self {
    case .unreadThenNotDetermined: .notDetermined
    case .unreadThenAuthorized: .authorized
    case .notDetermined, .authorized, .denied: nil
    }
  }
}

/// 권한 고르기 섹션.
struct ExampleAuthorizationSection: View {
  @Binding var selection: ExampleAuthorization

  var body: some View {
    Section("알림 권한") {
      Picker("알림 권한", selection: self.$selection) {
        ForEach(ExampleAuthorization.allCases) { option in
          Text(option.title).tag(option)
        }
      }
      .pickerStyle(.inline)
      .labelsHidden()
    }
  }
}
