import LocalNotificationInterface
import Testing
@testable import OnboardingFeature

/// 끝내기 콜백을 모은다.
@MainActor
final class OutcomeRecorder {
  private(set) var outcomes: [OnboardingOutcome] = []

  func record(_ outcome: OnboardingOutcome) {
    self.outcomes.append(outcome)
  }
}

@MainActor
struct OnboardingModelTests {
  let recorder = OutcomeRecorder()

  func makeModel(_ authorization: NotificationAuthorization? = nil) -> OnboardingModel {
    let recorder = self.recorder
    return OnboardingModel(notificationAuthorization: authorization, onFinished: { recorder.record($0) })
  }

  /// ③장까지 넘긴 모델.
  func makeModelOnLastPage(_ authorization: NotificationAuthorization? = nil) -> OnboardingModel {
    let model = self.makeModel(authorization)
    model.skipButtonTapped()
    return model
  }

  nonisolated static let undecided: [NotificationAuthorization?] = [nil, .notDetermined]
  nonisolated static let decided: [NotificationAuthorization?] = [.authorized, .provisional, .denied]

  // MARK: 처음

  @Test("처음은 ①장, 끝내지 않음, 권한은 init 값", arguments: Self.undecided + Self.decided)
  func initialState(authorization: NotificationAuthorization?) {
    let model = self.makeModel(authorization)
    #expect(model.page == .dDays)
    #expect(!model.isFinished)
    #expect(model.notificationAuthorization == authorization)
    #expect(self.recorder.outcomes.isEmpty)
  }

  // MARK: 장 넘기기

  @Test("[다음]: ①→②→③, ③ 에서는 그대로")
  func next() {
    let model = self.makeModel()
    model.nextButtonTapped()
    #expect(model.page == .folders)
    model.nextButtonTapped()
    #expect(model.page == .notifications)
    model.nextButtonTapped()
    #expect(model.page == .notifications)
    #expect(self.recorder.outcomes.isEmpty)
  }

  @Test("[건너뛰기]: ①→③")
  func skipFromFirst() {
    let model = self.makeModel()
    model.skipButtonTapped()
    #expect(model.page == .notifications)
  }

  @Test("[건너뛰기]: ②→③, ③ 에서는 그대로")
  func skipFromSecond() {
    let model = self.makeModel()
    model.nextButtonTapped()
    model.skipButtonTapped()
    #expect(model.page == .notifications)
    model.skipButtonTapped()
    #expect(model.page == .notifications)
    #expect(self.recorder.outcomes.isEmpty)
  }

  @Test("밀어서 넘김: 바꾸고, 같은 장이면 그대로")
  func pageChanged() {
    let model = self.makeModel()
    model.pageChanged(.notifications)
    #expect(model.page == .notifications)
    model.pageChanged(.notifications)
    #expect(model.page == .notifications)
    model.pageChanged(.folders)
    #expect(model.page == .folders)
    model.pageChanged(.dDays)
    #expect(model.page == .dDays)
    #expect(self.recorder.outcomes.isEmpty)
  }

  // MARK: 끝내기

  @Test("[알림 받기]: 권한 nil·미결정이면 요청 결과 한 번", arguments: Self.undecided)
  func notificationsWhenUndecided(authorization: NotificationAuthorization?) {
    let model = self.makeModelOnLastPage(authorization)
    model.notificationsButtonTapped()
    #expect(model.isFinished)
    #expect(self.recorder.outcomes == [.requestNotifications])
  }

  @Test("[알림 받기]: 권한이 정해졌으면 요청 없이 끝냄", arguments: Self.decided)
  func notificationsWhenDecided(authorization: NotificationAuthorization?) {
    let model = self.makeModelOnLastPage(authorization)
    model.notificationsButtonTapped()
    #expect(model.isFinished)
    #expect(self.recorder.outcomes == [.done])
  }

  @Test("[알림 받기] 를 누른 차례에 권한이 정해져 있으면 요청 없이 끝냄")
  func notificationsAfterAuthorizationDecided() {
    let model = self.makeModelOnLastPage(nil)
    model.notificationAuthorizationChanged(.denied)
    model.notificationsButtonTapped()
    #expect(self.recorder.outcomes == [.done])
  }

  @Test("[나중에]: 끝냄 한 번")
  func later() {
    let model = self.makeModelOnLastPage(.notDetermined)
    model.laterButtonTapped()
    #expect(model.isFinished)
    #expect(self.recorder.outcomes == [.done])
  }

  @Test("[시작하기]: 끝냄 한 번")
  func start() {
    let model = self.makeModelOnLastPage(.authorized)
    model.startButtonTapped()
    #expect(model.isFinished)
    #expect(self.recorder.outcomes == [.done])
  }

  /// 끝내기 버튼 셋.
  enum FinishButton: CaseIterable {
    case notifications
    case later
    case start

    @MainActor
    func tap(_ model: OnboardingModel) {
      switch self {
      case .notifications: model.notificationsButtonTapped()
      case .later: model.laterButtonTapped()
      case .start: model.startButtonTapped()
      }
    }
  }

  @Test("끝내기 버튼을 두 번 눌러도(섞어서도) 콜백은 한 번", arguments: FinishButton.allCases, FinishButton.allCases)
  func finishOnlyOnce(first: FinishButton, second: FinishButton) {
    let model = self.makeModelOnLastPage(.notDetermined)
    first.tap(model)
    second.tap(model)
    #expect(self.recorder.outcomes.count == 1)
  }

  @Test("①·②장에서는 끝내기 이벤트가 와도 끝내지 않는다", arguments: [OnboardingPage.dDays, .folders], FinishButton.allCases)
  func finishIgnoredBeforeLastPage(page: OnboardingPage, button: FinishButton) {
    let model = self.makeModel(.notDetermined)
    model.pageChanged(page)
    button.tap(model)
    #expect(!model.isFinished)
    #expect(model.page == page)
    #expect(self.recorder.outcomes.isEmpty)
  }

  @Test("끝낸 뒤에는 [다음]·[건너뛰기]·밀어서 넘김이 장을 바꾸지 않는다")
  func pageFrozenAfterFinish() {
    let model = self.makeModelOnLastPage(.notDetermined)
    model.laterButtonTapped()
    model.nextButtonTapped()
    model.skipButtonTapped()
    model.pageChanged(.dDays)
    model.pageChanged(.folders)
    #expect(model.page == .notifications)
    #expect(self.recorder.outcomes == [.done])
  }

  // MARK: 권한

  @Test("권한 바뀜: nil → 거부면 [시작하기], → 미결정이면 다시 [알림 받기]")
  func authorizationChanged() {
    let model = self.makeModel(nil)
    #expect(model.asksForNotifications)
    model.notificationAuthorizationChanged(.denied)
    #expect(model.notificationAuthorization == .denied)
    #expect(!model.asksForNotifications)
    model.notificationAuthorizationChanged(.notDetermined)
    #expect(model.notificationAuthorization == .notDetermined)
    #expect(model.asksForNotifications)
  }

  @Test("끝낸 뒤 권한이 바뀌어도 상태만 바뀌고 콜백은 없다")
  func authorizationChangedAfterFinish() {
    let model = self.makeModelOnLastPage(nil)
    model.laterButtonTapped()
    model.notificationAuthorizationChanged(.authorized)
    #expect(model.notificationAuthorization == .authorized)
    #expect(self.recorder.outcomes == [.done])
  }

  @Test("[알림 받기]·[나중에] 를 보이는 것은 권한 nil·미결정일 때", arguments: [
    (NotificationAuthorization?.none, true),
    (.notDetermined, true),
    (.authorized, false),
    (.provisional, false),
    (.denied, false),
  ])
  func asksForNotifications(authorization: NotificationAuthorization?, expected: Bool) {
    #expect(self.makeModel(authorization).asksForNotifications == expected)
  }
}
