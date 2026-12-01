import LocalNotificationInterface
import Observation

/// 첫 실행 안내 3장의 상태.
///
/// - 장: ①·② 는 [다음]·[건너뛰기](→③)·밀어서 넘기기. ③ 에서 끝낸다.
/// - ③장 버튼: 권한이 nil(아직 읽기 전)·미결정이면 [알림 받기]·[나중에], 정해졌으면(허용·임시 허용·거부) [시작하기] 하나.
///   권한은 App 이 읽어 `notificationAuthorizationChanged(_:)` 로 넘긴다 (Client 를 부르지 않는다).
/// - 끝내기: ③장 버튼으로만, 모델 하나당 한 번 `onFinished` 를 부른다 (두 번 누름·덮개가 사라지는 중 누름은 무시).
///   [알림 받기] 를 누른 차례에 권한이 이미 정해져 있으면 `.done` 이라 쓸모없는 요청 회차를 만들지 않는다.
///   끝낸 뒤에는 장도 바뀌지 않는다.
@MainActor
@Observable
public final class OnboardingModel {
  /// 보이는 장.
  public private(set) var page: OnboardingPage = .dDays
  /// App 이 넘긴 알림 권한. nil = 아직 읽기 전 (미결정과 같은 버튼).
  public private(set) var notificationAuthorization: NotificationAuthorization?
  /// ③장 버튼으로 끝냄.
  public private(set) var isFinished = false

  @ObservationIgnored private let onFinished: @MainActor (OnboardingOutcome) -> Void

  public init(
    notificationAuthorization: NotificationAuthorization?,
    onFinished: @escaping @MainActor (OnboardingOutcome) -> Void
  ) {
    self.notificationAuthorization = notificationAuthorization
    self.onFinished = onFinished
  }

  /// ③장에서 [알림 받기]·[나중에] 를 보인다 (권한이 nil·미결정). false 면 [시작하기] 하나.
  public var asksForNotifications: Bool {
    self.notificationAuthorization == nil || self.notificationAuthorization == .notDetermined
  }

  /// 밀어서 넘김 (TabView 선택 바뀜).
  public func pageChanged(_ page: OnboardingPage) {
    guard !self.isFinished, self.page != page else { return }
    self.page = page
  }

  /// ①·② [다음]. ③ 에서는 무시.
  public func nextButtonTapped() {
    guard !self.isFinished, let next = self.page.next else { return }
    self.page = next
  }

  /// ①·② [건너뛰기]: ③장(알림)으로.
  public func skipButtonTapped() {
    guard !self.isFinished else { return }
    self.page = .notifications
  }

  /// ③ [알림 받기].
  public func notificationsButtonTapped() {
    self.finish(self.asksForNotifications ? .requestNotifications : .done)
  }

  /// ③ [나중에].
  public func laterButtonTapped() {
    self.finish(.done)
  }

  /// ③ [시작하기] (권한이 이미 정해짐).
  public func startButtonTapped() {
    self.finish(.done)
  }

  /// App 이 읽은 알림 권한. 끝낸 뒤에 와도 무해하다.
  public func notificationAuthorizationChanged(_ status: NotificationAuthorization) {
    self.notificationAuthorization = status
  }

  /// ③장에서 한 번만 끝낸다 (①·② 에는 끝내기 버튼이 없지만 지킨다).
  private func finish(_ outcome: OnboardingOutcome) {
    guard !self.isFinished, self.page == .notifications else { return }
    self.isFinished = true
    self.onFinished(outcome)
  }
}
