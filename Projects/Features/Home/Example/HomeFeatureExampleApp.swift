import DesignSystem
import HomeFeature
import SwiftUI

/// App 없이 홈 목록과 디데이 상세만 띄우는 데모 앱. 시나리오(정상(기본 폴더만)·직접 만든 폴더 여럿·폴더 없음·폴더 읽기 실패·
/// 빈 목록·불러오기 오류·삭제 실패·손상된 썸네일·느린 압축본 읽기·압축본 읽기 실패·압축본 없음)를 골라 Fake 로 확인한다.
/// 정상 시나리오는 사진 있는 카드와 없는 카드(폴더 색 기본 배경, 미분류는 기본 배경)가 섞여 있고 위에 폴더 칩 줄이 있다.
/// 카드를 누르면 상세가 push 되고(`ExampleFlow`), 상세 [편집] 은 편집 화면 대신 흉내 확인창(사진 바꿔 저장·사진 지워 저장·
/// 폴더 바꿔 저장·제목 바꿔 저장·삭제)을 띄워 결과를 홈·상세에 넘긴다. 홈 툴바 [앱 정보] 는 App 과 같이 앱 정보 시트를 띄운다.
/// 목록 맨 위 "화면 모드" 로 라이트·다크를, "동작 줄이기" 로 움직임(`AppMotion`)을, "글자 크기" 로 큰 글자를 고른다.
/// 글꼴·팔레트는 App 과 같이 `AppAppearance.apply()`·`appTheme()` 로 둔다.
/// 확인할 것(펠트 도형): 칩 줄의 펠트 캡슐(고름 색 바뀜, 아이콘 칩과 아이콘 없는 칩 높이가 같음), 빈 목록 [디데이 추가]·불러오기 오류
/// [다시 시도] 펠트 버튼(누름 0.97배, 동작 줄이기면 흐려짐), 상세 폴더 행·미분류 행 원. AX5 에서 캡슐 양 끝이 반원 그대로인지.
/// 확인할 것(큰 글자): AX3·AX5 에서 카드가 글자를 따라 길어지고 카운트가 글자 줄 아래로 내려가는지, 제목·날짜·나이 줄(정상 시나리오
/// '엄마 생일', [생일] 칩)이 잘리지 않는지, 상세 헤더도 같이 쌓이는지. 기본 글자 크기에서는 카드가 3:2 그대로인지.
@main
struct HomeFeatureExampleApp: App {
  @State private var clock = ExampleClock()
  @State private var session: ExampleSession?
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
          Section("시나리오") {
            ForEach(ExampleScenario.allCases) { scenario in
              Button(scenario.title) {
                self.session = ExampleSession(scenario: scenario, flow: scenario.makeFlow(clock: self.clock))
              }
            }
          }
        }
        .navigationTitle("Home 예제")
        .navigationDestination(item: self.$session) { session in
          ExampleScreen(flow: session.flow, clock: self.clock)
        }
      }
      .appTheme()
      .preferredColorScheme(self.colorScheme.colorScheme)
      .appReduceMotion(self.reduceMotion.value)
      .exampleDynamicTypeSize(self.dynamicTypeSize.value)
    }
  }
}

/// 고른 시나리오와 그 흐름. 흐름은 App 의 `@State` 가 소유한다.
struct ExampleSession: Identifiable, Hashable {
  let id = UUID()
  let scenario: ExampleScenario
  let flow: ExampleFlow

  static func == (lhs: Self, rhs: Self) -> Bool {
    lhs.id == rhs.id
  }

  func hash(into hasher: inout Hasher) {
    hasher.combine(self.id)
  }
}

/// 홈 화면 + "하루 뒤로" 버튼 (재정렬 수동 확인용) + 상세 push.
struct ExampleScreen: View {
  let flow: ExampleFlow
  let clock: ExampleClock

  var body: some View {
    HomeView(model: self.flow.homeModel)
      .safeAreaInset(edge: .bottom) {
        Button("하루 뒤로") {
          self.clock.advanceOneDay()
          self.flow.homeModel.calendarDayChanged()
        }
        .buttonStyle(.borderedProminent)
        .padding()
      }
      .navigationDestination(item: Binding(
        get: { self.flow.detail },
        set: { session in
          if session == nil {
            self.flow.detailDismissed()
          }
        }
      )) { session in
        ExampleDetailScreen(flow: self.flow, model: session.model)
      }
      .sheet(isPresented: Binding(
        get: { self.flow.isInfoPresented },
        set: { isPresented in
          if !isPresented {
            self.flow.infoDismissed()
          }
        }
      )) {
        AppInfoView()
          .appTheme()
      }
  }
}

/// 상세 화면 + 흉내 편집 확인창 (Example 전용 문구라 String Catalog 밖).
struct ExampleDetailScreen: View {
  let flow: ExampleFlow
  let model: DDayDetailModel

  var body: some View {
    DDayDetailView(model: self.model)
      .confirmationDialog(
        "흉내 편집",
        isPresented: Binding(
          get: { self.flow.editingDDay != nil },
          set: { isPresented in
            if !isPresented {
              self.flow.editDialogDismissed()
            }
          }
        ),
        titleVisibility: .visible,
        presenting: self.flow.editingDDay
      ) { dDay in
        Button("사진 바꿔 저장") { self.flow.replacePhotoTapped(dDay) }
        Button("사진 지워 저장") { self.flow.removePhotoTapped(dDay) }
        Button("폴더 바꿔 저장") { self.flow.changeFolderTapped(dDay) }
        Button("제목 바꿔 저장") { self.flow.renameTapped(dDay) }
        Button("삭제", role: .destructive) { self.flow.deleteTapped(dDay) }
        Button("취소", role: .cancel) {}
      } message: { dDay in
        Text(verbatim: "\(dDay.title) 를 편집 화면 대신 바로 저장소에 저장한다")
      }
  }
}
