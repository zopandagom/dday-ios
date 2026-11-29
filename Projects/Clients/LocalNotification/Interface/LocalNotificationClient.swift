import Foundation

/// 로컬 알림: 권한 상태·요청, 이 앱의 대기 요청 교체(썸네일 첨부), 알림 탭으로 연 디데이 전달, 알림 설정 화면 열기.
public protocol LocalNotificationClient: Sendable {
  /// 지금 권한 상태. 실패하는 API 가 아니다.
  func authorizationStatus() async -> NotificationAuthorization
  /// 알림·소리 권한을 요청하고(미결정이면 시스템 프롬프트, 사용자가 고를 때까지 돌아오지 않는다) 요청 뒤 상태를 돌려준다.
  /// 이미 정해진 상태에서 부르면 프롬프트가 뜰 수 있으므로 부르는 쪽이 `.notDetermined` 일 때만 부른다.
  /// 시스템 에러는 로그에 남기고 다시 읽은 상태를 돌려준다 (던지지 않는다).
  func requestAuthorization() async -> NotificationAuthorization
  /// 이 앱의 대기 요청을 모두 지우고 `requests` 를 그 순서로 추가한다. 앞에서 `LocalNotificationLimits.maximumPendingCount`
  /// 개까지만 쓴다. 빈 배열이면 지우기만 한다. 하나라도 추가에 실패하면 나머지를 끝까지 추가한 뒤 `.scheduleFailed`
  /// (이때 보고서는 없다). 썸네일이 있으면 첨부하고, 첨부하지 못하면 썸네일 없이 넣는다(보고서의 `attachmentFailedCount`).
  /// 부르는 쪽이 겹치지 않게 한 번에 하나씩 부른다. 취소는 보지 않는다.
  func replacePending(
    _ requests: [NotificationRequest]
  ) async throws(LocalNotificationError) -> NotificationScheduleReport
  /// 사용자가 이 앱의 알림을 눌러 연(기본 동작) 디데이 id. 부를 때마다 새 스트림을 돌려주고 앞에 돌려준 스트림은 끝낸다
  /// (소비자는 하나). 구독 중인 스트림이 없거나 소비 Task 가 취소돼 끝난 동안 온 탭은 가장 최근 하나를 보관했다가 다음 스트림의
  /// 첫 값으로 준다 (콜드 스타트 탭은 구독 전에 온다). 구독 중에 소비가 밀리면 최신 하나만 남긴다(`.bufferingNewest(1)`).
  /// userInfo 에서 id 를 읽지 못한 탭은 내보내지 않는다.
  func openedDDayIDs() -> AsyncStream<UUID>
  /// 이 앱의 알림 설정 화면(설정 앱)을 연다. 열었으면 true, URL 을 만들 수 없거나 시스템이 열지 못하면 false.
  /// 사용자에게 따로 보이는 실패는 없다 (부르는 쪽은 결과를 화면에 쓰지 않는다).
  func openSettings() async -> Bool
}
