import Foundation
import LocalNotificationInterface
import Synchronization

/// 메모리에 대기 요청을 두는 로컬 알림 Fake. 지연·게이트는 없다 (겹침 테스트는 부르는 쪽 테스트가 따로 막는다).
///
/// - `requestAuthorization`: 횟수를 세고, 상태가 `.notDetermined` 면 `statusAfterRequest` 로 바꾼 뒤 돌려준다.
///   정해진 상태면 그대로 돌려준다.
/// - `replacePending`: 횟수를 세고 대기 요청을 비운다. 상태가 `allowsScheduling` 이 아니면 추가하지 않고, 요청이 비어
///   있지 않으면 `.scheduleFailed` (실제 시스템도 미결정 상태의 add 가 실패한다). 허용이면 앞
///   `LocalNotificationLimits.maximumPendingCount` 개를 넣는다. `failNextReplace` 를 걸었으면 그 호출은 같은 처리를
///   한 뒤 `.scheduleFailed` 를 던진다 (걸어 둔 실패는 그 한 번에 쓰인다). 성공이면 보고서(넣은 수, 첨부 실패 수)를
///   돌려준다. 첨부 실패는 `setAttachmentsFail(true)` 일 때 넣은 요청 중 썸네일이 있는 것 수이고 요청은 그대로 들어간다.
/// - `openedDDayIDs`·`simulateOpen`: Impl 과 같은 규칙으로 알림 탭을 흉내 낸다. 부를 때마다 새 스트림(`.bufferingNewest(1)`)을
///   만들고 앞 스트림은 끝낸다. 구독 중인 스트림이 없거나 소비 Task 취소로 끝났으면 가장 최근 탭 하나를 보관했다가 다음 스트림의
///   첫 값으로 준다 (보관 id 는 잠금 안에서 넣고, 앞 스트림 `finish()` 만 잠금 밖에서 한다). 구독 횟수는
///   `openSubscriptionCount`.
/// - `openSettings`: 횟수를 세고 init 의 `opensSettings` 를 돌려준다. 상태는 바꾸지 않는다 (설정 앱에서 바꾼 것은
///   `setStatus` 로 흉내 낸다).
public final class LocalNotificationClientFake: LocalNotificationClient {
  private struct State {
    var status: NotificationAuthorization
    var requestAuthorizationCount = 0
    var pending: [NotificationRequest] = []
    var replaceCount = 0
    var failsNextReplace = false
    var openSettingsCount = 0
    var failsAttachments = false
    var openContinuation: AsyncStream<UUID>.Continuation?
    var heldOpen: UUID?
    var openSubscriptionCount = 0
  }

  private let state: Mutex<State>
  private let statusAfterRequest: NotificationAuthorization
  private let opensSettings: Bool

  public init(
    status: NotificationAuthorization = .authorized,
    statusAfterRequest: NotificationAuthorization = .authorized,
    opensSettings: Bool = true
  ) {
    self.state = Mutex(State(status: status))
    self.statusAfterRequest = statusAfterRequest
    self.opensSettings = opensSettings
  }

  /// 지금 권한 상태.
  public var status: NotificationAuthorization {
    self.state.withLock { $0.status }
  }

  /// 설정 앱에서 권한을 바꾼 것처럼 상태를 바꾼다 (대기 요청은 그대로).
  public func setStatus(_ status: NotificationAuthorization) {
    self.state.withLock { $0.status = status }
  }

  /// `requestAuthorization` 을 부른 횟수.
  public var requestAuthorizationCount: Int {
    self.state.withLock { $0.requestAuthorizationCount }
  }

  /// 지금 대기 요청 (추가한 순서).
  public var pending: [NotificationRequest] {
    self.state.withLock { $0.pending }
  }

  /// `replacePending` 을 부른 횟수.
  public var replaceCount: Int {
    self.state.withLock { $0.replaceCount }
  }

  /// 다음 `replacePending` 한 번: 지우고 추가는 하되 `.scheduleFailed` 를 던진다.
  public func failNextReplace() {
    self.state.withLock { $0.failsNextReplace = true }
  }

  /// 켜면 썸네일이 있는 요청을 모두 첨부 실패로 센다 (요청은 그대로 `pending` 에 들어간다).
  public func setAttachmentsFail(_ fails: Bool) {
    self.state.withLock { $0.failsAttachments = fails }
  }

  /// `openedDDayIDs` 를 부른 횟수.
  public var openSubscriptionCount: Int {
    self.state.withLock { $0.openSubscriptionCount }
  }

  /// 사용자가 이 디데이의 알림을 누른 것처럼 구독 중인 스트림에 넣는다 (구독이 없으면 최신 하나를 보관).
  public func simulateOpen(dDayID: UUID) {
    self.state.withLock { state in
      guard let continuation = state.openContinuation else {
        state.heldOpen = dDayID
        return
      }
      if case .terminated = continuation.yield(dDayID) {
        state.openContinuation = nil
        state.heldOpen = dDayID
      }
    }
  }

  /// `openSettings` 를 부른 횟수.
  public var openSettingsCount: Int {
    self.state.withLock { $0.openSettingsCount }
  }

  public func authorizationStatus() async -> NotificationAuthorization {
    self.status
  }

  public func requestAuthorization() async -> NotificationAuthorization {
    self.state.withLock { state in
      state.requestAuthorizationCount += 1
      if state.status == .notDetermined {
        state.status = self.statusAfterRequest
      }
      return state.status
    }
  }

  public func replacePending(
    _ requests: [NotificationRequest]
  ) async throws(LocalNotificationError) -> NotificationScheduleReport {
    let result = self.state.withLock { state -> NotificationScheduleReport? in
      state.replaceCount += 1
      let failsNext = state.failsNextReplace
      state.failsNextReplace = false
      guard state.status.allowsScheduling else {
        state.pending = []
        // 실제 시스템도 허용이 아니면 add 가 실패한다. 넣을 요청이 없으면 지우기만 해 성공.
        guard !failsNext, requests.isEmpty else { return nil }
        return NotificationScheduleReport(addedCount: 0, attachmentFailedCount: 0)
      }
      let added = Array(requests.prefix(LocalNotificationLimits.maximumPendingCount))
      state.pending = added
      guard !failsNext else { return nil }
      let attachmentFailed = state.failsAttachments ? added.count(where: { $0.thumbnail != nil }) : 0
      return NotificationScheduleReport(addedCount: added.count, attachmentFailedCount: attachmentFailed)
    }
    guard let result else {
      throw .scheduleFailed
    }
    return result
  }

  public func openedDDayIDs() -> AsyncStream<UUID> {
    let (stream, continuation) = AsyncStream.makeStream(of: UUID.self, bufferingPolicy: .bufferingNewest(1))
    let previous = self.state.withLock { state -> AsyncStream<UUID>.Continuation? in
      state.openSubscriptionCount += 1
      let previous = state.openContinuation
      state.openContinuation = continuation
      if let held = state.heldOpen {
        continuation.yield(held)
        state.heldOpen = nil
      }
      return previous
    }
    previous?.finish()
    return stream
  }

  public func openSettings() async -> Bool {
    self.state.withLock { $0.openSettingsCount += 1 }
    return self.opensSettings
  }
}
