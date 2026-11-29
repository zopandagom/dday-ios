import Core
import Foundation
import LocalNotificationInterface
import LocalNotificationTesting
import Testing

struct LocalNotificationClientFakeTests {
  /// `thumbnailEvery` 가 있으면 그 간격의 요청(0, n, 2n, ...)에 썸네일을 넣는다.
  private func requests(_ count: Int, thumbnailEvery: Int? = nil) -> [NotificationRequest] {
    let day = CalendarDay(year: 2027, month: 3, day: 14) ?? CalendarDay(Date(timeIntervalSince1970: 0), in: .gmt)
    return (0 ..< count).map { index in
      NotificationRequest(
        id: "r\(index)",
        dDayID: UUID(uuidString: "00000000-0000-0000-0000-00000000000A") ?? UUID(),
        title: "t\(index)",
        body: "b\(index)",
        day: day,
        time: .defaultReminderTime,
        thumbnail: thumbnailEvery.flatMap { index.isMultiple(of: $0) ? Data([0xFF, 0xD8, UInt8(index % 256)]) : nil }
      )
    }
  }

  private func id(_ value: Int) -> UUID {
    UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", value)) ?? UUID()
  }

  @Test("미결정에서 요청하면 statusAfterRequest 로 바뀐다", arguments: [NotificationAuthorization.authorized, .denied])
  func requestFromNotDetermined(after: NotificationAuthorization) async {
    let fake = LocalNotificationClientFake(status: .notDetermined, statusAfterRequest: after)
    #expect(await fake.authorizationStatus() == .notDetermined)
    #expect(await fake.requestAuthorization() == after)
    #expect(await fake.authorizationStatus() == after)
    #expect(fake.requestAuthorizationCount == 1)
  }

  @Test("정해진 상태에서 요청하면 그대로", arguments: [NotificationAuthorization.denied, .provisional, .authorized])
  func requestFromDetermined(status: NotificationAuthorization) async {
    let fake = LocalNotificationClientFake(status: status, statusAfterRequest: .notDetermined)
    #expect(await fake.requestAuthorization() == status)
    #expect(fake.status == status)
    #expect(fake.requestAuthorizationCount == 1)
  }

  @Test("허용이면 지우고 새로 넣는다, 앞 64개까지")
  func replaceAllowed() async throws {
    let fake = LocalNotificationClientFake()
    _ = try await fake.replacePending(self.requests(3))
    _ = try await fake.replacePending(self.requests(70))
    #expect(fake.pending.count == LocalNotificationLimits.maximumPendingCount)
    #expect(fake.pending == Array(self.requests(70).prefix(64)))
    _ = try await fake.replacePending([])
    #expect(fake.pending.isEmpty)
    #expect(fake.replaceCount == 3)
  }

  @Test("임시 허용도 예약한다")
  func replaceProvisional() async throws {
    let fake = LocalNotificationClientFake(status: .provisional)
    _ = try await fake.replacePending(self.requests(2))
    #expect(fake.pending.map(\.id) == ["r0", "r1"])
  }

  @Test("허용이 아니면 비우기만 하고, 넣을 요청이 있으면 scheduleFailed", arguments: [NotificationAuthorization.notDetermined, .denied])
  func replaceNotAllowed(status: NotificationAuthorization) async throws {
    let fake = LocalNotificationClientFake()
    _ = try await fake.replacePending(self.requests(2))
    fake.setStatus(status)
    await #expect(throws: LocalNotificationError.scheduleFailed) { _ = try await fake.replacePending(self.requests(2)) }
    #expect(fake.pending.isEmpty)
    _ = try await fake.replacePending([])
    #expect(fake.pending.isEmpty)
    #expect(fake.replaceCount == 3)
  }

  @Test("failNextReplace 는 다음 한 번만: 넣기는 하고 실패를 던진다")
  func failNextReplaceOnce() async throws {
    let fake = LocalNotificationClientFake()
    fake.failNextReplace()
    await #expect(throws: LocalNotificationError.scheduleFailed) { _ = try await fake.replacePending(self.requests(2)) }
    #expect(fake.pending.map(\.id) == ["r0", "r1"])
    _ = try await fake.replacePending(self.requests(1))
    #expect(fake.pending.map(\.id) == ["r0"])
  }

  @Test("setStatus 는 대기 요청을 건드리지 않는다")
  func setStatusKeepsPending() async throws {
    let fake = LocalNotificationClientFake()
    _ = try await fake.replacePending(self.requests(2))
    fake.setStatus(.denied)
    #expect(await fake.authorizationStatus() == .denied)
    #expect(fake.pending.count == 2)
  }

  @Test("openSettings 는 횟수를 세고 init 값을 돌려주며 상태는 그대로", arguments: [true, false])
  func openSettings(opens: Bool) async {
    let fake = LocalNotificationClientFake(status: .denied, opensSettings: opens)
    #expect(await fake.openSettings() == opens)
    #expect(await fake.openSettings() == opens)
    #expect(fake.openSettingsCount == 2)
    #expect(fake.status == .denied)
    #expect(fake.requestAuthorizationCount == 0)
    #expect(fake.replaceCount == 0)
  }

  @Test("보고서: 넣은 수(64 자름), 첨부 실패는 0")
  func reportAddedCount() async throws {
    let fake = LocalNotificationClientFake()
    let three = try await fake.replacePending(self.requests(3, thumbnailEvery: 1))
    #expect(three == NotificationScheduleReport(addedCount: 3, attachmentFailedCount: 0))
    let many = try await fake.replacePending(self.requests(70, thumbnailEvery: 1))
    #expect(many == NotificationScheduleReport(addedCount: 64, attachmentFailedCount: 0))
    let none = try await fake.replacePending([])
    #expect(none == NotificationScheduleReport(addedCount: 0, attachmentFailedCount: 0))
  }

  @Test("setAttachmentsFail: 넣은 요청 중 썸네일 있는 것만 첨부 실패로 세고 요청은 그대로 들어간다")
  func attachmentsFail() async throws {
    let fake = LocalNotificationClientFake()
    fake.setAttachmentsFail(true)
    let requests = self.requests(5, thumbnailEvery: 2)
    let report = try await fake.replacePending(requests)
    #expect(report == NotificationScheduleReport(addedCount: 5, attachmentFailedCount: 3))
    #expect(fake.pending == requests)
    // 64 를 넘는 요청의 썸네일은 세지 않는다 (0, 2, ..., 62 → 32개).
    let many = try await fake.replacePending(self.requests(70, thumbnailEvery: 2))
    #expect(many == NotificationScheduleReport(addedCount: 64, attachmentFailedCount: 32))
    fake.setAttachmentsFail(false)
    let restored = try await fake.replacePending(requests)
    #expect(restored == NotificationScheduleReport(addedCount: 5, attachmentFailedCount: 0))
  }

  @Test("권한 없음 + 빈 배열은 (0, 0) 보고서")
  func reportNotAllowedEmpty() async throws {
    let fake = LocalNotificationClientFake(status: .denied)
    let report = try await fake.replacePending([])
    #expect(report == NotificationScheduleReport(addedCount: 0, attachmentFailedCount: 0))
  }

  @Test("simulateOpen: 구독 전 탭은 최신 하나만 보관해 첫 값으로, 구독 중에는 순서대로", .timeLimit(.minutes(1)))
  func simulateOpenBeforeAndAfterSubscribe() async {
    let fake = LocalNotificationClientFake()
    fake.simulateOpen(dDayID: self.id(1))
    fake.simulateOpen(dDayID: self.id(2))
    var iterator = fake.openedDDayIDs().makeAsyncIterator()
    #expect(await iterator.next() == self.id(2))
    fake.simulateOpen(dDayID: self.id(3))
    #expect(await iterator.next() == self.id(3))
    fake.simulateOpen(dDayID: self.id(4))
    #expect(await iterator.next() == self.id(4))
    #expect(fake.openSubscriptionCount == 1)
  }

  @Test("두 번 구독하면 앞 스트림이 끝나고 뒤 스트림이 이어받는다", .timeLimit(.minutes(1)))
  func secondSubscriptionFinishesFirst() async {
    let fake = LocalNotificationClientFake()
    let first = fake.openedDDayIDs()
    let second = fake.openedDDayIDs()
    var firstIterator = first.makeAsyncIterator()
    #expect(await firstIterator.next() == nil)
    fake.simulateOpen(dDayID: self.id(1))
    var secondIterator = second.makeAsyncIterator()
    #expect(await secondIterator.next() == self.id(1))
    #expect(fake.openSubscriptionCount == 2)
  }

  @Test("소비 Task 가 취소된 뒤 탭은 보관했다가 다음 구독의 첫 값으로", .timeLimit(.minutes(1)))
  func openAfterConsumerCancelled() async {
    let fake = LocalNotificationClientFake()
    let stream = fake.openedDDayIDs()
    let consumer = Task {
      for await _ in stream {}
    }
    consumer.cancel()
    await consumer.value
    fake.simulateOpen(dDayID: self.id(5))
    var iterator = fake.openedDDayIDs().makeAsyncIterator()
    #expect(await iterator.next() == self.id(5))
  }
}
