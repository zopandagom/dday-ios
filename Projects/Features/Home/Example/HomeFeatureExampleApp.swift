import DesignSystem
import HomeFeature
import SwiftUI

/// App 없이 홈 목록과 디데이 상세만 띄우는 데모 앱. 시나리오(정상(기본 폴더만)·직접 만든 폴더 여럿·폴더 없음·폴더 읽기 실패·
/// 빈 목록·불러오기 오류·삭제 실패·손상된 썸네일·느린 압축본 읽기·압축본 읽기 실패·압축본 없음)를 골라 Fake 로 확인한다.
/// 정상 시나리오는 사진 있는 카드와 없는 카드(폴더 색 기본 배경, 미분류는 기본 배경)가 섞여 있고 위에 폴더 칩 줄이 있다.
/// 카드를 누르면 상세가 push 되고(`ExampleFlow`), 상세 [편집] 은 편집 화면 대신 흉내 확인창(사진 바꿔 저장·사진 지워 저장·
/// 폴더 바꿔 저장·제목 바꿔 저장·날짜 바꿔 저장·3초 뒤 동작·삭제)을 띄워 결과를 홈·상세에 넘긴다. 홈·상세의 "하루 뒤로" 는 Example 시계를
/// 하루 미루고 둘 다에 날짜 변경을 넘긴다. 홈 툴바 [앱 정보] 는 App 과 같이 앱 정보 시트를 띄운다.
/// 목록 맨 위 "화면 모드" 로 라이트·다크를, "동작 줄이기" 로 움직임(`AppMotion`)을, "글자 크기" 로 큰 글자를 고른다.
/// 글꼴·팔레트는 App 과 같이 `AppAppearance.apply()`·`appTheme()` 로 둔다.
/// 확인할 것(펠트 도형): 칩 줄의 펠트 캡슐(고름 색 바뀜, 아이콘 칩과 아이콘 없는 칩 높이가 같음), 빈 목록 [디데이 추가]·불러오기 오류
/// [다시 시도] 펠트 버튼(누름 0.97배, 동작 줄이기면 흐려짐), 상세 폴더 행·미분류 행 원. AX5 에서 캡슐 양 끝이 반원 그대로인지.
/// 확인할 것(큰 글자): AX3·AX5 에서 카드가 글자를 따라 길어지고 카운트가 글자 줄 아래로 내려가는지, 제목·날짜·나이 줄(정상 시나리오
/// '엄마 생일', [생일] 칩)이 잘리지 않는지, 상세 헤더도 같이 쌓이는지. 기본 글자 크기에서는 카드가 3:2 그대로인지.
/// 확인할 것(기념일): '증조할머니 생신'(1900 매년)·'새 다이어리'(오늘 시작 D+)·'먼 미래 약속'(2050) 상세 정보 맨 아래 [기념일] 행에
/// 요약("다음 300일 · D-25", 오늘이 기념일이면 "오늘 1주년")과 화살표가 보이고, 누르면 목록 화면이 push 되며 오늘 행이 화면 가운데에
/// 온다(처음 묶음 끝으로 튀지 않음). 아래로 내려 다른 곳을 본 뒤 뒤로 → 다시 [기념일] 이면 또 오늘 행이 가운데다.
/// 상세 [편집] 의 "3초 뒤 날짜 바꿔 저장" 뒤 목록을 띄워 다른 위치로 스크롤해 두면 새 스케줄로 바뀌며 오늘 행으로 다시 가고,
/// "3초 뒤 제목 바꿔 저장"·"3초 뒤 하루 뒤로" 는 위치가 그대로다(하루 뒤로는 오늘 배지만 옮겨 간다). "3초 뒤 삭제" 는 상세·목록이
/// 함께 닫혀 홈으로, "3초 뒤 다른 디데이로 바꾸기" 는 목록이 pop 애니메이션으로 빠지고 아래에 새 디데이 상세가 보이며 뒤로 가면
/// 홈이다(목록 목적지가 상세 `.id` 바깥이라). "느린 압축본 읽기 (3초)" 에서 사진 있는 카드 상세가 뜨자마자 [기념일] 을 눌러 두면
/// 압축본이 도착해도 목록이 저절로 빠지지 않고, "압축본 읽기 실패" 에서 목록을 띄운 채 홈 화면에 갔다 돌아와도 목록이 남는다.
/// 다크·AX5 에서 [기념일] 행(요약이 아래로 쌓임)과 목록 행이 잘리지 않고, VoiceOver 로 [기념일] 행이 한 버튼으로 읽히는지.
/// 확인할 것(기념일 체크): 목록 위 고정 칩 [100일 단위]·[연 단위](켜지면 원 배지 안 체크 + Blush Pink, 끄면 빈 원). '증조할머니
/// 생신'(1900 매년)은 첫 행만 D-DAY 이고 그 뒤 해마다 "N주년"(1901 = 1주년), [연 단위] 를 끄면 해마다 행이 사라지고 켜면
/// 돌아오며 누를 때마다 오늘 행이 가운데로 온다. 둘 다 끄면 디데이 날짜·오늘 행만('먼 미래 약속'은 오늘·2050 D-DAY)이고 끝까지
/// 내려도 멈추지 않으며, 상세 [기념일] 요약도 체크를 따른다(디데이 날짜가 지났으면 화살표만). 끈 뒤 뒤로 → 홈 → 같은 카드 →
/// [기념일] 이면 그대로, 상세 [편집] 으로 제목을 바꿔 저장해도 그대로. "기념일 보기 저장 실패" 는 칩이 바뀌었다가 원래대로 +
/// 알림창(오류 햅틱), [확인] 뒤 다시 누를 수 있다. "느린 기념일 보기 저장 (2초)" 는 2초 안에 연달아 눌러도 화면은 누른 대로 바로
/// 바뀌고, 끝난 뒤 다시 열면 마지막 상태다. AX5 에서 칩이 세로로 쌓이고 잘리지 않으며, VoiceOver 는 켜진 칩을 "선택됨" 으로
/// 읽고 칩 묶음에 들어갈 때 "표시할 기념일" 이다.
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
          self.flow.advanceOneDayTapped(clock: self.clock)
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
        // App 과 같이 세션이 바뀌면 새 View 를 만든다 ("3초 뒤 다른 디데이로 바꾸기").
        ExampleDetailScreen(flow: self.flow, model: session.model, clock: self.clock)
          .id(session.id)
          // 기념일 목록: App 과 같이 `.id` 바깥이라 세션이 바뀌어도 이 목적지는 남고 item 만 nil 이 되어 목록이 빠진다.
          .navigationDestination(item: Binding(
            get: { self.flow.presentedTimeline },
            set: { item in
              if item == nil {
                self.flow.timelineDismissed(detailSessionID: session.id)
              }
            }
          )) { timeline in
            DDayTimelineView(model: timeline.model)
          }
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

/// 상세 화면 + "하루 뒤로" 버튼 + 흉내 편집 확인창 (Example 전용 문구라 String Catalog 밖).
struct ExampleDetailScreen: View {
  let flow: ExampleFlow
  let model: DDayDetailModel
  let clock: ExampleClock

  var body: some View {
    DDayDetailView(model: self.model)
      .safeAreaInset(edge: .bottom) {
        Button("하루 뒤로") {
          self.flow.advanceOneDayTapped(clock: self.clock)
        }
        .buttonStyle(.borderedProminent)
        .padding()
      }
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
        Button("날짜 바꿔 저장") { self.flow.changeDateTapped(dDay) }
        // 3초 안에 [기념일] 목록 화면을 띄워 두고 결과가 목록 화면 위에서 반영되는 것을 본다.
        Button("3초 뒤 날짜 바꿔 저장") { self.flow.delayed { self.flow.changeDateTapped(dDay) } }
        Button("3초 뒤 제목 바꿔 저장") { self.flow.delayed { self.flow.renameTapped(dDay) } }
        Button("3초 뒤 하루 뒤로") { self.flow.delayed { self.flow.advanceOneDayTapped(clock: self.clock) } }
        Button("3초 뒤 삭제") { self.flow.delayed { self.flow.deleteTapped(dDay) } }
        Button("3초 뒤 다른 디데이로 바꾸기") { self.flow.delayed { self.flow.switchDetailTapped() } }
        Button("삭제", role: .destructive) { self.flow.deleteTapped(dDay) }
        Button("취소", role: .cancel) {}
      } message: { dDay in
        Text(verbatim: "\(dDay.title) 를 편집 화면 대신 바로 저장소에 저장한다")
      }
  }
}
