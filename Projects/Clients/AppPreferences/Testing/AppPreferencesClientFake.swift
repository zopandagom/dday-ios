import AppPreferencesInterface
import Synchronization

/// 메모리에 표시를 두는 앱 설정 Fake. 호출 사이 상태가 남아 class + Mutex 다.
///
/// - `hasCompletedOnboarding`: 지금 표시 (init 값, `markOnboardingCompleted` 뒤 true).
/// - `markOnboardingCompleted`: 횟수를 세고 표시를 true 로 둔다.
public final class AppPreferencesClientFake: AppPreferencesClient {
  private struct State {
    var isOnboardingCompleted: Bool
    var markCount = 0
  }

  private let state: Mutex<State>

  public init(isOnboardingCompleted: Bool = false) {
    self.state = Mutex(State(isOnboardingCompleted: isOnboardingCompleted))
  }

  /// `markOnboardingCompleted` 를 부른 횟수.
  public var markCount: Int {
    self.state.withLock { $0.markCount }
  }

  public func hasCompletedOnboarding() -> Bool {
    self.state.withLock { $0.isOnboardingCompleted }
  }

  public func markOnboardingCompleted() {
    self.state.withLock { state in
      state.isOnboardingCompleted = true
      state.markCount += 1
    }
  }
}
