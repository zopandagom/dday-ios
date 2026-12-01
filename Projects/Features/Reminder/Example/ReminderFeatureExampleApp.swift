import Core
import DDayStoreInterface
import Foundation
import LocalNotificationInterface
import LocalNotificationTesting
import Observation
import ReminderFeature
import SwiftUI

/// App 없이 알림 예약 흐름만 돌려 보는 데모 앱. 시나리오(권한·실패)를 고르면 Fake 로 `ReminderModel` 을 만들고,
/// App 의 시점(앱 실행·복귀·디데이 변경·첫 실행 안내 [알림 받기])을 버튼으로 보내 상태와 예약 목록(`scheduledRequests`, 썸네일 유무)을 보인다.
/// 알림 탭은 Fake 의 `simulateOpen` 으로 흉내 내고, 흉내 낸 화면 상태(시트·홈 상태·떠 있는 상세)로 계산한
/// `ReminderOpenDecision` 을 "마지막 탭 판단" 에 보인다 (판단을 화면 상태에 적용하지는 않는다).
/// 영어 문구는 `-AppleLanguages "(en)"` 로 실행해 본다.
@main
struct ReminderFeatureExampleApp: App {
  @State private var session: ExampleSession?

  var body: some Scene {
    WindowGroup {
      NavigationStack {
        List {
          Section("시나리오") {
            ForEach(ExampleScenario.allCases) { scenario in
              Button {
                self.session = ExampleSession(scenario: scenario)
              } label: {
                HStack {
                  Text(scenario.title)
                  Spacer()
                  if self.session?.scenario == scenario {
                    Image(systemName: "checkmark")
                  }
                }
              }
            }
          }
          if let session = self.session {
            ExampleSessionSections(session: session)
          }
        }
        .navigationTitle("Reminder 예제")
      }
    }
  }
}

/// 알림 탭 판단에 넣을 떠 있는 상세 (흉내).
enum ExamplePresentedDetail: String, CaseIterable, Identifiable {
  case none
  case exam
  case couple

  var id: Self { self }

  var title: String {
    switch self {
    case .none: "없음"
    case .exam: "기말고사"
    case .couple: "우리 사귄 날"
    }
  }

  var dDayID: UUID? {
    switch self {
    case .none: nil
    case .exam: ExampleDDays.id(1)
    case .couple: ExampleDDays.id(3)
    }
  }
}

extension ReminderOpenDecision.HomeState {
  /// 개발용 문구 (카탈로그 밖).
  var exampleTitle: String {
    switch self {
    case .loading: "불러오는 중"
    case .loadFailed: "실패"
    case .loaded: "불러옴"
    }
  }

  static let exampleCases: [Self] = [.loading, .loadFailed, .loaded]
}

/// 고른 시나리오의 모델과 Fake. Example 이 소유한다.
@MainActor
@Observable
final class ExampleSession {
  let scenario: ExampleScenario
  let model: ReminderModel
  let fake: LocalNotificationClientFake
  private(set) var authorizationChanges: [NotificationAuthorization] = []
  /// 알림 탭 판단에 넣는 흉내 상태.
  private(set) var isSheetPresented = false
  private(set) var homeState: ReminderOpenDecision.HomeState = .loaded
  private(set) var presentedDetail: ExamplePresentedDetail = .none
  /// 마지막으로 받은 탭의 디데이 제목과 그 판단 (처음 nil).
  private(set) var lastOpen: (title: String, decision: ReminderOpenDecision)?
  @ObservationIgnored private let sampleDDays: [DDay]
  /// Fake 의 기록 (Fake 는 Observable 이 아니라 이벤트를 처리한 뒤 여기에 복사해야 화면이 바로 바뀐다).
  private(set) var requestAuthorizationCount = 0
  private(set) var pendingCount = 0
  private(set) var openSettingsCount = 0

  init(scenario: ExampleScenario) {
    let today = CalendarDay(Date(), in: .autoupdatingCurrent)
    let setup = scenario.makeSetup(today: today)
    let box = ExampleSessionBox()
    self.scenario = scenario
    self.fake = setup.fake
    self.sampleDDays = ExampleDDays.samples(today: today)
    self.model = ReminderModel(
      store: setup.store,
      notifications: setup.notifications,
      now: { Date() },
      timeZone: { .autoupdatingCurrent },
      onAuthorizationChanged: { box.session?.authorizationChanges.append($0) },
      onNotificationOpened: { box.session?.notificationOpened($0) }
    )
    box.session = self
  }

  /// 이벤트 하나를 모델에 보내고, 끝나면 Fake 기록을 화면 상태로 복사한다.
  func send(_ event: @MainActor (ReminderModel) async -> Void) async {
    await event(self.model)
    self.refreshFakeRecords()
  }

  /// 설정 앱에서 허용으로 바꾸고 돌아온 것처럼.
  func allowInSettings() async {
    self.fake.setStatus(.authorized)
    await self.send { await $0.sceneBecameActive() }
  }

  /// 사용자가 이 디데이 알림을 누른 것처럼 (Fake 의 탭 흉내).
  func openTapped(dDayID: UUID) {
    self.fake.simulateOpen(dDayID: dDayID)
  }

  func sheetPresentedChanged(_ isPresented: Bool) {
    self.isSheetPresented = isPresented
  }

  func homeStateChanged(_ state: ReminderOpenDecision.HomeState) {
    self.homeState = state
  }

  func presentedDetailChanged(_ detail: ExamplePresentedDetail) {
    self.presentedDetail = detail
  }

  /// 모델 콜백. 디데이는 샘플 목록에서 찾는다 (홈이 불러옴이 아니면 nil, App 의 홈 목록과 같은 입력).
  private func notificationOpened(_ dDayID: UUID) {
    let sample = self.sampleDDays.first { $0.id == dDayID }
    let dDay = self.homeState == .loaded ? sample : nil
    let decision = ReminderOpenDecision.decide(
      isSheetPresented: self.isSheetPresented,
      home: self.homeState,
      dDay: dDay,
      presentedDetailDDayID: self.presentedDetail.dDayID
    )
    self.lastOpen = (sample?.title ?? "지워진 디데이", decision)
  }

  private func refreshFakeRecords() {
    self.requestAuthorizationCount = self.fake.requestAuthorizationCount
    self.pendingCount = self.fake.pending.count
    self.openSettingsCount = self.fake.openSettingsCount
  }
}

/// init 안에서 self 를 콜백에 넘기기 위한 약한 상자 (App 의 `flowReference` 와 같은 방식).
@MainActor
private final class ExampleSessionBox {
  weak var session: ExampleSession?
}

/// 이벤트 버튼·상태 줄·알림 탭 흉내·예약 목록.
struct ExampleSessionSections: View {
  let session: ExampleSession

  private var model: ReminderModel {
    self.session.model
  }

  var body: some View {
    Section("이벤트") {
      Button("앱 실행") { Task { await self.session.send { await $0.appLaunched() } } }
      Button("앱 복귀") { Task { await self.session.send { await $0.sceneBecameActive() } } }
      Button("디데이 변경 (권한 요청)") {
        Task { await self.session.send { await $0.dDaysChanged(requestAuthorizationIfNeeded: true) } }
      }
      Button("디데이 변경") {
        Task { await self.session.send { await $0.dDaysChanged(requestAuthorizationIfNeeded: false) } }
      }
      Button("안내 [알림 받기] (권한 요청)") {
        Task { await self.session.send { await $0.notificationsRequested() } }
      }
      Button("설정에서 허용으로 바꾸기") { Task { await self.session.allowInSettings() } }
      Button("설정 열기") { Task { await self.session.send { await $0.notificationSettingsRequested() } } }
    }
    Section("상태") {
      LabeledContent("권한", value: self.model.authorization.map { String(describing: $0) } ?? "-")
      LabeledContent("회차 도는 중", value: self.model.isScheduling ? "예" : "아니오")
      LabeledContent("마지막 결과", value: self.model.lastOutcome.map { String(describing: $0) } ?? "-")
      LabeledContent("권한 요청 횟수", value: String(self.session.requestAuthorizationCount))
      LabeledContent("대기 요청 수 (Fake)", value: String(self.session.pendingCount))
      LabeledContent("설정 열기 횟수", value: String(self.session.openSettingsCount))
      LabeledContent(
        "권한 변경 콜백",
        value: self.session.authorizationChanges.map { String(describing: $0) }.joined(separator: ", ")
      )
    }
    ExampleOpenSection(session: self.session)
    Section("예약 목록 (\(String(self.model.scheduledRequests.count)))") {
      ReminderRequestListView(requests: self.model.scheduledRequests)
    }
  }
}

/// 알림 탭 흉내: 탭 버튼, 판단에 넣는 흉내 상태, 마지막 탭 판단. 이 섹션이 보이는 동안 세션의 모델로 알림 탭을 구독한다
/// (세션 정체가 키라 같은 시나리오를 다시 골라 새 세션이 생겨도 앞 구독이 취소되고 새 Fake 를 구독한다. 목록이 섹션을
/// 내려 구독이 끊긴 동안의 탭은 Fake 가 최신 하나를 보관했다가 다시 구독할 때 준다).
private struct ExampleOpenSection: View {
  let session: ExampleSession

  var body: some View {
    Section("알림 탭") {
      Button("알림 탭: 기말고사") { self.session.openTapped(dDayID: ExampleDDays.id(1)) }
      Button("알림 탭: 지워진 디데이") { self.session.openTapped(dDayID: ExampleDDays.id(99)) }
      Toggle("시트 떠 있음", isOn: Binding(
        get: { self.session.isSheetPresented },
        set: { self.session.sheetPresentedChanged($0) }
      ))
      Picker("홈 상태", selection: Binding(
        get: { self.session.homeState },
        set: { self.session.homeStateChanged($0) }
      )) {
        ForEach(ReminderOpenDecision.HomeState.exampleCases, id: \.self) { state in
          Text(state.exampleTitle).tag(state)
        }
      }
      Picker("떠 있는 상세", selection: Binding(
        get: { self.session.presentedDetail },
        set: { self.session.presentedDetailChanged($0) }
      )) {
        ForEach(ExamplePresentedDetail.allCases) { detail in
          Text(detail.title).tag(detail)
        }
      }
      LabeledContent("마지막 탭 판단", value: self.lastOpenText)
    }
    .task(id: ObjectIdentifier(self.session)) {
      await self.session.model.notificationOpensObserved()
    }
  }

  private var lastOpenText: String {
    guard let lastOpen = self.session.lastOpen else { return "-" }
    return "\(lastOpen.title) → \(Self.describe(lastOpen.decision))"
  }

  private static func describe(_ decision: ReminderOpenDecision) -> String {
    switch decision {
    case .ignore: "ignore"
    case .hold: "hold"
    case .closeDetail: "closeDetail"
    case .keep: "keep"
    case let .replaceDetail(dDay): "replaceDetail(\(dDay.title))"
    case let .pushDetail(dDay): "pushDetail(\(dDay.title))"
    }
  }
}
