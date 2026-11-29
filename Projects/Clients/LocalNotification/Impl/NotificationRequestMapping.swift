import Core
import Foundation
import LocalNotificationInterface
import UserNotifications

/// UserNotifications 값과 Interface 값 사이의 변환 (순수, 시스템 호출 없음).
enum NotificationRequestMapping {
  /// userInfo 에 디데이 id(`uuidString`)를 넣는 키.
  static let dDayIDKey = "dDayID"
  /// 썸네일 첨부의 식별자 (요청마다 첨부는 하나).
  static let attachmentIdentifier = "thumbnail"
  /// 앱이 떠 있을 때 온 알림을 어떻게 보일지 (`willPresent` 가 돌려주는 값): 배너·알림 센터 목록·소리.
  static let presentationOptions: UNNotificationPresentationOptions = [.banner, .list, .sound]

  /// 알림 userInfo 의 디데이 id. 키 없음·문자열 아님·UUID 아님이면 nil (그 탭은 무시한다).
  static func dDayID(from userInfo: [AnyHashable: Any]) -> UUID? {
    guard let string = userInfo[self.dDayIDKey] as? String else { return nil }
    return UUID(uuidString: string)
  }

  /// `ephemeral` 은 App Clip 전용이라 오지 않지만 오면 허용으로 본다. 모르는 값도 허용으로 보고 예약을 시도한다
  /// (허용되지 않았으면 add 가 실패해 `.scheduleFailed` 로그만 남는다. 프롬프트·거부 안내를 잘못 띄우지 않는다).
  static func authorization(from status: UNAuthorizationStatus) -> NotificationAuthorization {
    switch status {
    case .notDetermined: .notDetermined
    case .denied: .denied
    case .authorized: .authorized
    case .provisional: .provisional
    case .ephemeral: .authorized
    @unknown default: .authorized
    }
  }

  /// 그레고리력의 연·월·일·시·분. 시간대는 넣지 않는다 (시뮬레이터 실행 값으로 정했다):
  /// - 기기 달력이 그레고리력이면 달력도 넣지 않는다. 울릴 때의 기기 시간대로 해석돼 시간대를 옮겨도 그곳의 그 시각에 울린다.
  ///   (달력을 넣으면 그 달력의 시간대가 예약할 때 기기 시간대로 채워져 저장되고, 옮긴 뒤에도 예약할 때 시간대의 그 시각에 울린다.)
  /// - 그 밖의 달력(불교력 등)이면 그레고리력을 넣는다. 넣지 않으면 기기 달력으로 해석해 다음 울림 시각이 없어 울리지 않는다.
  ///   이때는 예약할 때 시간대에 고정되고, 앱을 열면(다시 예약) 맞춰진다.
  static func dateComponents(day: CalendarDay, time: TimeOfDay, deviceCalendar: Calendar) -> DateComponents {
    DateComponents(
      calendar: deviceCalendar.identifier == .gregorian ? nil : Calendar(identifier: .gregorian),
      year: day.year,
      month: day.month,
      day: day.day,
      hour: time.hour,
      minute: time.minute
    )
  }

  /// `attachment` 가 있으면 그 하나만 붙인다 (없으면 첨부 없음).
  static func content(
    for request: NotificationRequest,
    attachment: UNNotificationAttachment? = nil
  ) -> UNMutableNotificationContent {
    let content = UNMutableNotificationContent()
    content.title = request.title
    content.body = request.body
    content.sound = .default
    content.userInfo = [self.dDayIDKey: request.dDayID.uuidString]
    if let attachment {
      content.attachments = [attachment]
    }
    return content
  }

  /// 한 번 울리는 달력 트리거 요청. `attachment` 는 썸네일 첨부(없으면 nil). `deviceCalendar` 는 기기 달력
  /// (`Calendar.current`, 테스트는 주입).
  static func request(
    for request: NotificationRequest,
    attachment: UNNotificationAttachment? = nil,
    deviceCalendar: Calendar = .current
  ) -> UNNotificationRequest {
    let trigger = UNCalendarNotificationTrigger(
      dateMatching: self.dateComponents(day: request.day, time: request.time, deviceCalendar: deviceCalendar),
      repeats: false
    )
    return UNNotificationRequest(
      identifier: request.id,
      content: self.content(for: request, attachment: attachment),
      trigger: trigger
    )
  }
}
