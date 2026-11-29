import Foundation
import UserNotifications

/// `UNUserNotificationCenter` delegate: 앱이 떠 있을 때 배너를 보이고, 알림 탭(기본 동작)의 디데이 id 를 relay 로 넘긴다.
///
/// 완료 핸들러 판만 구현한다. async 판 `didReceive` 는 Swift 가 완료 핸들러를 메인 밖에서 불러 백그라운드 → 탭에서
/// UIKit 단언으로 크래시한다 (시뮬레이터 실행 값). 시스템은 두 메서드를 메인 스레드에서 부르고, 응답·완료 핸들러는 메서드 밖으로
/// 넘기지 않는다. center 의 delegate 는 weak 라 `LocalNotificationClientImpl` 이 강하게 소유한다.
/// 로그는 남기지 않는다 (id·제목은 사용자 데이터).
final class NotificationCenterDelegate: NSObject, UNUserNotificationCenterDelegate, Sendable {
  let relay: NotificationOpenRelay

  init(relay: NotificationOpenRelay) {
    self.relay = relay
  }

  func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    completionHandler(NotificationRequestMapping.presentationOptions)
  }

  /// 기본 동작(알림 본문 탭)이고 userInfo 에서 디데이 id 를 읽으면 넘긴다. 그 밖(닫기 등·해석 실패)은 무시한다.
  func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void
  ) {
    if response.actionIdentifier == UNNotificationDefaultActionIdentifier,
       let id = NotificationRequestMapping.dDayID(from: response.notification.request.content.userInfo)
    {
      self.relay.deliver(id)
    }
    completionHandler()
  }
}
