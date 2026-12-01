import Foundation
import Observation
import OnboardingFeature

/// 떠 있는 안내. 모델은 이 세션이 소유한다.
struct ExampleOnboardingSession {
  let id: UUID
  let model: OnboardingModel
}

/// App 의 첫 실행 흐름 흉내: 표시(Bool)가 없으면 안내를 띄우고, 결과가 오면 표시를 쓰고 안내를 내린다.
/// 권한 요청 회차는 없으므로 결과만 줄로 보인다. 표시는 Fake Client 대신 이 Bool 로 흉내 낸다
/// (Onboarding 은 AppPreferences 에 의존하지 않아 Example 에 그 Testing 이 연결되지 않는다).
@MainActor
@Observable
final class ExampleLaunch {
  /// 안내를 끝낸 적 있음 (App 의 `onboarding.completed` 표시).
  private(set) var hasCompleted = false
  /// 떠 있는 안내.
  private(set) var session: ExampleOnboardingSession?
  /// 마지막으로 끝낸 방법.
  private(set) var lastOutcome: OnboardingOutcome?
  /// 마지막 [다시 실행] 이 표시가 있어 안내 없이 홈으로 간 경우.
  private(set) var relaunchShowedHome = false

  /// [처음 실행]: 표시를 지우고 안내를 띄운다.
  func firstLaunchTapped(authorization: ExampleAuthorization) {
    self.hasCompleted = false
    self.lastOutcome = nil
    self.present(authorization: authorization)
  }

  /// [다시 실행]: 표시가 없을 때만 안내를 띄운다.
  func relaunchTapped(authorization: ExampleAuthorization) {
    self.relaunchShowedHome = self.hasCompleted
    guard !self.hasCompleted else { return }
    self.present(authorization: authorization)
  }

  private func present(authorization: ExampleAuthorization) {
    self.relaunchShowedHome = false
    let sessionID = UUID()
    let model = OnboardingModel(
      notificationAuthorization: authorization.initial,
      onFinished: { [weak self] outcome in self?.finished(outcome, sessionID: sessionID) }
    )
    self.session = ExampleOnboardingSession(id: sessionID, model: model)
    if let later = authorization.later {
      Task {
        try? await Task.sleep(for: .seconds(1))
        model.notificationAuthorizationChanged(later)
      }
    }
  }

  /// App 과 같은 순서: 떠 있는 세션일 때만 표시 쓰기 → 안내 내림.
  private func finished(_ outcome: OnboardingOutcome, sessionID: UUID) {
    guard self.session?.id == sessionID else { return }
    self.hasCompleted = true
    self.lastOutcome = outcome
    self.session = nil
  }
}
