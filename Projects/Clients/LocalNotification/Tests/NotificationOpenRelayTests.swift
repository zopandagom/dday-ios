import Foundation
import Testing
@testable import LocalNotificationImpl

@Suite(.timeLimit(.minutes(1)))
struct NotificationOpenRelayTests {
  private func id(_ value: Int) -> UUID {
    UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", value)) ?? UUID()
  }

  @Test("구독 전 탭 두 번: 최신 하나만 보관해 첫 값으로")
  func heldBeforeSubscribe() async {
    let relay = NotificationOpenRelay()
    relay.deliver(self.id(1))
    relay.deliver(self.id(2))
    var iterator = relay.stream().makeAsyncIterator()
    #expect(await iterator.next() == self.id(2))
    relay.deliver(self.id(3))
    #expect(await iterator.next() == self.id(3))
  }

  @Test("구독 중에는 순서대로")
  func deliverWhileSubscribed() async {
    let relay = NotificationOpenRelay()
    var iterator = relay.stream().makeAsyncIterator()
    relay.deliver(self.id(1))
    #expect(await iterator.next() == self.id(1))
    relay.deliver(self.id(2))
    #expect(await iterator.next() == self.id(2))
  }

  @Test("새 stream() 은 앞 스트림을 끝내고(앞 루프 종료) 뒤 스트림이 이어받는다")
  func newStreamFinishesPrevious() async {
    let relay = NotificationOpenRelay()
    let first = relay.stream()
    let firstLoop = Task {
      var received: [UUID] = []
      for await id in first {
        received.append(id)
      }
      return received
    }
    let second = relay.stream()
    #expect(await firstLoop.value.isEmpty)
    relay.deliver(self.id(1))
    var iterator = second.makeAsyncIterator()
    #expect(await iterator.next() == self.id(1))
  }

  @Test("소비 Task 가 취소된 뒤 탭은 보관했다가 다음 stream() 의 첫 값으로")
  func deliverAfterConsumerCancelled() async {
    let relay = NotificationOpenRelay()
    let stream = relay.stream()
    let consumer = Task {
      for await _ in stream {}
    }
    consumer.cancel()
    await consumer.value
    relay.deliver(self.id(4))
    var iterator = relay.stream().makeAsyncIterator()
    #expect(await iterator.next() == self.id(4))
  }

  @Test("보관한 탭은 한 번만 준다: 다음 stream() 에는 남지 않는다")
  func heldDeliveredOnce() async {
    let relay = NotificationOpenRelay()
    relay.deliver(self.id(1))
    var first = relay.stream().makeAsyncIterator()
    #expect(await first.next() == self.id(1))
    var second = relay.stream().makeAsyncIterator()
    relay.deliver(self.id(2))
    #expect(await second.next() == self.id(2))
  }
}
