import DesignSystem
import OnboardingFeature
import SwiftUI

/// App 없이 첫 실행 안내를 띄우는 데모 앱. App 과 같이 홈(목록) 위 덮개(`onboardingOverlay`)로 띄우고
/// 결과가 오면 투명도로 내린다(동작 줄이기면 바로, `ExampleLaunch`).
///
/// 시나리오:
/// - 실행: [처음 실행](표시를 지우고 안내) / [다시 실행](표시가 없을 때만 안내, 있으면 "안내 없음: 홈").
///   표시 상태 줄과 마지막 결과 줄("알림 받기" = 권한 요청 회차를 부를 결과, "끝냄" = 덮개만 내림)을 본다.
/// - 알림 권한: 읽기 전 → 1초 뒤 미결정·허용 / 미결정 / 허용 / 거부. 미결정·읽기 전이면 ③장 [알림 받기]·[나중에],
///   정해졌으면 [시작하기] 하나. "읽기 전 → 1초 뒤 허용" 은 ③장에서 1초 안에 버튼이 [시작하기] 로 바뀐다.
/// - 화면 모드(라이트·다크)와 동작 줄이기: 장 표시 점 색 바뀜이 동작 줄이기면 짧은 easeInOut, 글자 버튼 눌림이 흐려짐.
/// - 글자 크기: 시스템 / 기본 최대 / AX3 / AX5.
/// 확인할 것: ①·② [다음]·[건너뛰기](→③)·밀어서 넘기기, [다음]·[건너뛰기] 장이 미끄러짐(동작 줄이기면 바로),
/// 장마다 버튼 영역 높이가 같아 일러스트가 튀지 않음, 두 번 눌러도 한 번 끝남, 덮개 사라짐이 투명도(동작 줄이기면 바로).
/// 펠트 도형: [다음]·[알림 받기]·[시작하기] 펠트 캡슐 버튼(누름 0.97배, 동작 줄이기면 흐려짐, 끝난 뒤 막히면 전체 흐림),
/// 장 표시 점이 펠트 원. AX5 에서 버튼 양 끝이 반원 그대로이고, 영어(`-AppleLanguages (en)`) AX5 ③장
/// [Turn On Notifications] 두 줄 글자가 펠트 안에 드는지.
/// 큰 글자(AX3·AX5): 세 장 모두 일러스트가 작아지고(120pt) 현재 장이 될 때(처음·밀기·[다음]·[건너뛰기]) 스크롤 막대가
/// 잠깐 깜빡이는지, 한국어·영어 본문을 끝까지 내려 다 보이는지 (기본 최대까지는 일러스트 280pt 그대로).
/// Example 은 [처음 실행] 으로 띄우므로 나타날 때도 투명도 애니메이션이 있다 (App 은 첫 프레임부터 바로 덮개).
/// 글꼴·팔레트는 App 과 같이 `AppAppearance.apply()`·`appTheme()` 로 둔다. 문구는 개발용이라 String Catalog 밖.
@main
struct OnboardingFeatureExampleApp: App {
  @State private var launch = ExampleLaunch()
  @State private var authorization = ExampleAuthorization.notDetermined
  @State private var colorScheme = ExampleColorScheme.system
  @State private var reduceMotion = ExampleReduceMotion.system
  @State private var dynamicTypeSize = ExampleDynamicTypeSize.system

  init() {
    AppAppearance.apply()
  }

  var body: some Scene {
    WindowGroup {
      NavigationStack {
        List {
          ExampleColorSchemeSection(selection: self.$colorScheme)
          ExampleReduceMotionSection(selection: self.$reduceMotion)
          ExampleDynamicTypeSizeSection(selection: self.$dynamicTypeSize)
          ExampleAuthorizationSection(selection: self.$authorization)
          Section("실행") {
            Button("처음 실행") { self.launch.firstLaunchTapped(authorization: self.authorization) }
            Button("다시 실행") { self.launch.relaunchTapped(authorization: self.authorization) }
            LabeledContent("본 적 있음", value: self.launch.hasCompleted ? "예" : "아니오")
            LabeledContent("마지막 결과", value: self.outcomeText)
            if self.launch.relaunchShowedHome {
              Text(verbatim: "안내 없음: 홈")
                .foregroundStyle(.secondary)
            }
          }
        }
        .navigationTitle("Onboarding 예제")
      }
      .appTheme()
      .onboardingOverlay(self.launch.session?.model)
      // 화면 모드·동작 줄이기·글자 크기는 덮개 바깥에 둔다: 덮개 사라짐(`appAnimation`)이 자기 위치의 환경에서 동작 줄이기를 읽는다.
      .preferredColorScheme(self.colorScheme.colorScheme)
      .appReduceMotion(self.reduceMotion.value)
      .exampleDynamicTypeSize(self.dynamicTypeSize.value)
    }
  }

  private var outcomeText: String {
    switch self.launch.lastOutcome {
    case .requestNotifications: "알림 받기"
    case .done: "끝냄"
    case nil: "없음"
    }
  }
}
