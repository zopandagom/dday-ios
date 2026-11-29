import Core
import Foundation
import LocalNotificationInterface
import Testing
import UserNotifications
@testable import LocalNotificationImpl

struct NotificationRequestMappingTests {
  private let dDayID = UUID(uuidString: "00000000-0000-0000-0000-00000000000A") ?? UUID()

  private func sample() throws -> NotificationRequest {
    try NotificationRequest(
      id: "dday.reminder.00000000-0000-0000-0000-00000000000A.2027-03-14.7",
      dDayID: self.dDayID,
      title: "시험",
      body: "7일 남았어요",
      day: #require(CalendarDay(year: 2027, month: 3, day: 7)),
      time: #require(TimeOfDay(hour: 9, minute: 5))
    )
  }

  @Test("권한 상태: 그대로 옮기고 ephemeral 은 허용으로")
  func authorization() {
    #expect(NotificationRequestMapping.authorization(from: .notDetermined) == .notDetermined)
    #expect(NotificationRequestMapping.authorization(from: .denied) == .denied)
    #expect(NotificationRequestMapping.authorization(from: .authorized) == .authorized)
    #expect(NotificationRequestMapping.authorization(from: .provisional) == .provisional)
    #expect(NotificationRequestMapping.authorization(from: .ephemeral) == .authorized)
  }

  @Test("예약할 수 있는 상태는 허용·임시 허용뿐")
  func allowsScheduling() {
    #expect(NotificationAuthorization.authorized.allowsScheduling)
    #expect(NotificationAuthorization.provisional.allowsScheduling)
    #expect(!NotificationAuthorization.notDetermined.allowsScheduling)
    #expect(!NotificationAuthorization.denied.allowsScheduling)
  }

  @Test("기기 달력이 그레고리력이면 달력·시간대 없이 연·월·일·시·분 (울릴 때의 기기 시간대로 해석)")
  func dateComponents() throws {
    let request = try self.sample()
    let components = NotificationRequestMapping.dateComponents(
      day: request.day,
      time: request.time,
      deviceCalendar: Calendar(identifier: .gregorian)
    )
    #expect(components.calendar == nil)
    #expect(components.timeZone == nil)
    #expect(components.year == 2027)
    #expect(components.month == 3)
    #expect(components.day == 7)
    #expect(components.hour == 9)
    #expect(components.minute == 5)
    #expect(components.second == nil)
  }

  @Test("기기 달력이 그레고리력이 아니면(불교력) 그레고리력을 넣는다 (예약할 때 시간대에 고정)")
  func dateComponentsNonGregorianDevice() throws {
    let request = try self.sample()
    let components = NotificationRequestMapping.dateComponents(
      day: request.day,
      time: request.time,
      deviceCalendar: Calendar(identifier: .buddhist)
    )
    #expect(components.calendar?.identifier == .gregorian)
    #expect(components.timeZone == nil)
    #expect(components.year == 2027)
    #expect(components.hour == 9)
  }

  /// 시스템 동작(시뮬레이터 실행 값)을 남기는 테스트: 트리거에 넣은 달력의 시간대가 울릴 시각을 고정한다.
  /// `nextTriggerDate()` 는 지금 시각 이후만 돌려주므로 날짜는 올해 + 10년 3월 7일로 잡는다 (미국 서머타임 시작 전이라
  /// 서울과 뉴욕은 늘 14시간 차이).
  @Test("시간대를 옮기면: 달력 없음은 그곳의 그 시각, 시간대가 든 달력을 넣으면 그 시간대의 그 시각")
  func nextTriggerDateAfterTimeZoneChange() throws {
    let year = Calendar(identifier: .gregorian).component(.year, from: Date()) + 10
    let day = try #require(CalendarDay(year: year, month: 3, day: 7))
    let time = try #require(TimeOfDay(hour: 9, minute: 5))
    let floating = NotificationRequestMapping.dateComponents(
      day: day,
      time: time,
      deviceCalendar: Calendar(identifier: .gregorian)
    )
    var seoulCalendar = Calendar(identifier: .gregorian)
    seoulCalendar.timeZone = try #require(TimeZone(identifier: "Asia/Seoul"))
    var pinned = floating
    pinned.calendar = seoulCalendar
    var newYorkCalendar = Calendar(identifier: .gregorian)
    newYorkCalendar.timeZone = try #require(TimeZone(identifier: "America/New_York"))
    var localCalendar = Calendar(identifier: .gregorian)
    localCalendar.timeZone = .current
    let fields: Set<Calendar.Component> = [.year, .month, .day, .hour, .minute]

    // 달력 없는 트리거는 계산할 때의 기기 시간대(테스트 프로세스)로 해석된다.
    let floatingDate = try #require(UNCalendarNotificationTrigger(dateMatching: floating, repeats: false)
      .nextTriggerDate())
    #expect(localCalendar.dateComponents(fields, from: floatingDate)
      == DateComponents(year: year, month: 3, day: 7, hour: 9, minute: 5))
    // 서울 시간대 달력을 넣은 트리거는 어디서든 서울 9:05 = 뉴욕 전날 19:05.
    let pinnedDate = try #require(UNCalendarNotificationTrigger(dateMatching: pinned, repeats: false)
      .nextTriggerDate())
    #expect(newYorkCalendar.dateComponents(fields, from: pinnedDate)
      == DateComponents(year: year, month: 3, day: 6, hour: 19, minute: 5))
  }

  @Test("요청: 식별자·제목·본문·소리·userInfo 디데이 id, 한 번만 울리는 달력 트리거")
  func request() throws {
    let request = try self.sample()
    let mapped = NotificationRequestMapping.request(for: request, deviceCalendar: Calendar(identifier: .gregorian))
    #expect(mapped.identifier == request.id)
    #expect(mapped.content.title == "시험")
    #expect(mapped.content.body == "7일 남았어요")
    #expect(mapped.content.sound != nil)
    #expect(mapped.content.userInfo as? [String: String] == ["dDayID": self.dDayID.uuidString])
    let trigger = try #require(mapped.trigger as? UNCalendarNotificationTrigger)
    #expect(trigger.repeats == false)
    #expect(trigger.dateComponents.year == 2027)
    #expect(trigger.dateComponents.month == 3)
    #expect(trigger.dateComponents.day == 7)
    #expect(trigger.dateComponents.hour == 9)
    #expect(trigger.dateComponents.minute == 5)
    #expect(trigger.dateComponents.timeZone == nil)
    #expect(trigger.dateComponents.calendar == nil)
  }

  @Test("userInfo 디데이 id: 올바른 uuidString 이면 id")
  func dDayIDFromUserInfo() throws {
    #expect(NotificationRequestMapping.dDayID(from: ["dDayID": self.dDayID.uuidString]) == self.dDayID)
    let mapped = try NotificationRequestMapping.content(for: self.sample())
    #expect(NotificationRequestMapping.dDayID(from: mapped.userInfo) == self.dDayID)
  }

  @Test("userInfo 디데이 id: 키 없음·문자열 아님·UUID 아닌 문자열은 nil")
  func dDayIDFromInvalidUserInfo() {
    #expect(NotificationRequestMapping.dDayID(from: [:]) == nil)
    #expect(NotificationRequestMapping.dDayID(from: ["other": self.dDayID.uuidString]) == nil)
    #expect(NotificationRequestMapping.dDayID(from: ["dDayID": 10]) == nil)
    #expect(NotificationRequestMapping.dDayID(from: ["dDayID": "not-a-uuid"]) == nil)
    #expect(NotificationRequestMapping.dDayID(from: ["dDayID": self.dDayID]) == nil)
  }

  @Test("첨부가 있으면 그 하나만 붙고 userInfo 는 그대로")
  func requestWithAttachment() throws {
    let directory = FileManager.default.temporaryDirectory
      .appendingPathComponent(UUID().uuidString, isDirectory: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    let url = try NotificationAttachmentFiles(directory: directory).write(Data([0xFF, 0xD8, 0xFF]))
    let attachment = try UNNotificationAttachment(identifier: NotificationRequestMapping.attachmentIdentifier, url: url)
    let request = try self.sample()
    let mapped = NotificationRequestMapping.request(
      for: request,
      attachment: attachment,
      deviceCalendar: Calendar(identifier: .gregorian)
    )
    #expect(mapped.content.attachments.count == 1)
    #expect(mapped.content.attachments.first?.identifier == "thumbnail")
    #expect(mapped.content.userInfo as? [String: String] == ["dDayID": self.dDayID.uuidString])
    #expect(mapped.identifier == request.id)
  }

  @Test("첨부가 없으면 첨부가 비어 있다 (썸네일이 있어도 매핑은 첨부를 만들지 않는다)")
  func requestWithoutAttachment() throws {
    let base = try self.sample()
    let request = NotificationRequest(
      id: base.id,
      dDayID: base.dDayID,
      title: base.title,
      body: base.body,
      day: base.day,
      time: base.time,
      thumbnail: Data([0xFF, 0xD8])
    )
    let mapped = NotificationRequestMapping.request(for: request, deviceCalendar: Calendar(identifier: .gregorian))
    #expect(mapped.content.attachments.isEmpty)
    #expect(mapped.content.userInfo as? [String: String] == ["dDayID": self.dDayID.uuidString])
  }

  @Test("앱이 떠 있을 때 보이는 방식: 배너·목록·소리")
  func presentationOptions() {
    #expect(NotificationRequestMapping.presentationOptions == [.banner, .list, .sound])
  }
}
