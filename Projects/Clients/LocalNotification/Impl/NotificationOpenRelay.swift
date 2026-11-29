import Foundation
import Synchronization

/// 알림 탭으로 연 디데이 id 를 구독자 하나에게 잇는다 (`LocalNotificationClient.openedDDayIDs` 계약).
///
/// - `stream()`: 부를 때마다 새 스트림(`.bufferingNewest(1)`)을 만들고 앞 스트림은 끝낸다. 보관한 탭이 있으면 첫 값으로 준다.
/// - `deliver(_:)`: 구독 중이면 스트림에 넣고, 구독이 없거나 소비 Task 취소로 스트림이 끝났으면(`yield` 가 `.terminated`)
///   가장 최근 하나만 보관한다.
///
/// 보관한 id 를 새 스트림에 넣는 것은 잠금 안에서 한다 (잠금 밖이면 그 사이 `deliver` 가 넣은 최신 id 를 옛 id 가 덮을 수
/// 있다). `yield` 는 소비자 재개를 예약할 뿐 이 잠금으로 돌아오지 않는다. 앞 스트림 `finish()` 만 잠금 밖에서 하고,
/// `onTermination` 은 쓰지 않는다 (끝남 콜백이 잠금에 다시 들어오는 경로를 만들지 않는다).
final class NotificationOpenRelay: Sendable {
  private struct State {
    var continuation: AsyncStream<UUID>.Continuation?
    var held: UUID?
  }

  private let state = Mutex(State())

  init() {}

  func stream() -> AsyncStream<UUID> {
    let (stream, continuation) = AsyncStream.makeStream(of: UUID.self, bufferingPolicy: .bufferingNewest(1))
    let previous = self.state.withLock { state -> AsyncStream<UUID>.Continuation? in
      let previous = state.continuation
      state.continuation = continuation
      if let held = state.held {
        continuation.yield(held)
        state.held = nil
      }
      return previous
    }
    previous?.finish()
    return stream
  }

  func deliver(_ id: UUID) {
    self.state.withLock { state in
      guard let continuation = state.continuation else {
        state.held = id
        return
      }
      if case .terminated = continuation.yield(id) {
        state.continuation = nil
        state.held = id
      }
    }
  }
}
