import ProjectDescription

// 모듈 이름의 단일 출처. 새 모듈은 여기에 이름(Feature·Shared 는 case, Client 는 static 상수)을 추가한 뒤 Projects/ 아래에 매니페스트를 만든다.
// 규칙은 docs/harness/ARCHITECTURE.md 의 "모듈 추가" 절 참고.

/// 외부 시스템(권한, 저장소, 시스템 서비스 등)을 감싸는 Client 모듈.
/// 각 Client 는 Interface / Impl / Testing / Tests 네 타깃으로 나뉜다.
/// 처음에는 Client 가 없을 수 있으므로(값이 없는 enum 은 raw value 를 가질 수 없다) static 상수로 추가한다.
public struct Client: Hashable, Sendable {
  public let rawValue: String

  public init(_ rawValue: String) {
    self.rawValue = rawValue
  }

  public var interface: String { "\(self.rawValue)Interface" }
  public var impl: String { "\(self.rawValue)Impl" }
  public var testing: String { "\(self.rawValue)Testing" }
  public var tests: String { "\(self.rawValue)Tests" }
  var path: Path { .relativeToRoot("Projects/Clients/\(self.rawValue)") }
}

public extension Client {
  // 예: static let photoLibrary = Client("PhotoLibrary")
  /// 디데이 저장소 (SwiftData).
  static let dDayStore = Client("DDayStore")
  /// 사진 선택 버튼(PhotosPicker)과 사진 처리(읽기·자르기·JPEG 만들기, ImageIO).
  static let photo = Client("Photo")
  /// 로컬 알림 (UserNotifications): 권한 상태·요청, 대기 요청 교체(썸네일 첨부), 알림 탭 전달(delegate)·떠 있을 때 배너,
  /// 이 앱의 알림 설정 화면 열기(UIKit).
  static let localNotification = Client("LocalNotification")
  /// 앱 설정 값 (UserDefaults): 첫 실행 안내를 끝냈다는 표시·달력 음력 보기. 동기 읽기·쓰기, 실패 없음.
  static let appPreferences = Client("AppPreferences")
}

/// 화면 단위 기능 모듈. Feature 끼리는 서로 의존하지 않는다.
/// 각 Feature 는 Feature / Tests / Example 세 타깃으로 나뉜다.
public enum Feature: String, CaseIterable {
  case home = "Home"
  /// 디데이 추가·수정 화면.
  case dDayEditor = "DDayEditor"
  /// 폴더 관리(목록·추가·수정·순서·삭제) 화면.
  case folderManager = "FolderManager"
  /// 알림 예약 흐름 (권한·다시 예약·알림 탭 구독과 열기 판단). 앱에 보이는 화면은 없고 Example 만 있다.
  case reminder = "Reminder"
  /// 첫 실행 안내 (3장: 디데이·사진 / 폴더·약속 / 알림). 결과는 App 이 받아 표시를 쓰고 알림 권한 요청 회차를 부른다.
  case onboarding = "Onboarding"
  /// 달력 보기 (월 그리드·고른 날 목록). 저장소를 읽지 않고 App 이 홈의 디데이·폴더를 넘긴다.
  case calendar = "Calendar"
  /// 홈 화면·잠금 화면 위젯의 화면과 순수 규칙 (디데이·달력). Model 없음(사용자 결정). 저장소는 읽기 전용 `DDayStoreReader`
  /// 로만 읽는다. 확장 진입점(WidgetKit·AppIntents 설정·타임라인 제공자)은 App 모듈의 `DDayWidget` 타깃이다.
  case widget = "Widget"

  public var name: String { "\(self.rawValue)Feature" }
  public var tests: String { "\(self.name)Tests" }
  public var example: String { "\(self.name)Example" }
  var path: Path { .relativeToRoot("Projects/Features/\(self.rawValue)") }
}

/// 여러 모듈이 함께 쓰는 공용 모듈 (도메인 값 타입, 공용 UI). Apple 데이터 프레임워크와 Client 에 의존하지 않는다.
/// 다른 Shared 는 `Project.shared(_:shared:)` 로만 의존한다 (예: DesignSystem → Core).
/// 각 Shared 모듈은 모듈 / Tests 두 타깃으로 나뉜다.
public enum Shared: String, CaseIterable {
  case core = "Core"
  /// 공용 UI (팔레트·글꼴·테마, 폴더 색·아이콘·이름 문구·칩·라벨). SwiftUI·UIKit 을 쓰고 Core 에 의존한다.
  case designSystem = "DesignSystem"

  public var name: String { self.rawValue }
  public var tests: String { "\(self.rawValue)Tests" }
  var path: Path { .relativeToRoot("Projects/Shared/\(self.rawValue)") }
}

public extension TargetDependency {
  static func client(interface client: Client) -> TargetDependency {
    .project(target: client.interface, path: client.path)
  }

  /// Impl 은 App(조립 지점)만 의존한다.
  static func client(impl client: Client) -> TargetDependency {
    .project(target: client.impl, path: client.path)
  }

  /// Testing 은 테스트 타깃과 Example 앱만 의존한다.
  static func client(testing client: Client) -> TargetDependency {
    .project(target: client.testing, path: client.path)
  }

  static func shared(_ shared: Shared) -> TargetDependency {
    .project(target: shared.name, path: shared.path)
  }

  static func feature(_ feature: Feature) -> TargetDependency {
    .project(target: feature.name, path: feature.path)
  }
}
