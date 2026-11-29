/// `replacePending` 이 끝까지 성공했을 때의 결과.
public struct NotificationScheduleReport: Equatable, Sendable {
  /// 추가한 요청 수 (앞 `LocalNotificationLimits.maximumPendingCount` 개 중 들어간 것. 성공이면 그 개수 전부).
  public let addedCount: Int
  /// 썸네일이 있었지만 첨부하지 못해 썸네일 없이 넣은 요청 수.
  public let attachmentFailedCount: Int

  public init(addedCount: Int, attachmentFailedCount: Int) {
    self.addedCount = addedCount
    self.attachmentFailedCount = attachmentFailedCount
  }
}
