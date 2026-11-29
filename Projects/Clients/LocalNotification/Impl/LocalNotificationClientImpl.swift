import Foundation
import LocalNotificationInterface
import os
import UIKit
import UserNotifications

/// `UNUserNotificationCenter` 로 로컬 알림을 다룬다. 메서드마다 `UNUserNotificationCenter.current()` 를 쓰고,
/// 알림 탭 delegate(`NotificationCenterDelegate`)·탭 relay·첨부 임시 파일을 가진다.
///
/// - `init`: delegate 를 center 에 붙인다(center 의 delegate 는 weak 라 이 객체가 강하게 소유). 콜드 스타트 탭을 받으려면
///   `didFinishLaunching` 전에 만들어야 하고(App 의 `init`), 둘을 만들면 마지막 것이 delegate 를 가져가므로 앱에 하나만 둔다.
/// - `requestAuthorization`: 알림·소리만 요청한다 (배지·임시 허용 없음). 에러는 로그만 남기고 다시 읽은 상태를 돌려준다.
/// - `replacePending`: 첨부 임시 디렉터리를 비우고, 대기 요청을 모두 지운 뒤(동기 호출, 뒤의 add 보다 먼저 처리된다)
///   앞 64개를 순서대로 추가한다. 64개를 넘게 넣으면 iOS 가 먼저 넣은 것부터 조용히 지우므로 여기서 자른다. 실패는 세고
///   끝까지 추가한다. 썸네일은 요청마다 `tmp/NotificationAttachments/<UUID>.jpg` 로 써서 첨부하고(add 가 시스템 저장소로 옮긴다),
///   쓰기·첨부 만들기·첨부 add 가 실패하면 썸네일 없이 넣는다(첨부 실패 수). 끝에 임시 디렉터리를 지운다.
/// - `openedDDayIDs`: relay 의 새 스트림. delegate 가 기본 동작 탭의 디데이 id 를 relay 로 넘긴다.
/// - 앱이 떠 있을 때 온 알림은 배너·목록·소리로 보인다 (`willPresent`).
/// - `openSettings`: UIKit 으로 이 앱의 알림 설정 화면(`openNotificationSettingsURLString`)을 연다 (앱 열기 부수효과).
/// 로그에는 개수·에러 도메인·코드·열기 결과만 남긴다 (제목·본문·날짜·식별자·파일 경로는 남기지 않는다, PRODUCT §1).
public final class LocalNotificationClientImpl: LocalNotificationClient {
  private static let logger = Logger(subsystem: "com.zopandagom.dday", category: "LocalNotification")

  private let relay: NotificationOpenRelay
  private let centerHandler: NotificationCenterDelegate
  private let attachmentFiles: NotificationAttachmentFiles

  public init() {
    let relay = NotificationOpenRelay()
    self.relay = relay
    self.centerHandler = NotificationCenterDelegate(relay: relay)
    self.attachmentFiles = NotificationAttachmentFiles()
    UNUserNotificationCenter.current().delegate = self.centerHandler
  }

  public func authorizationStatus() async -> NotificationAuthorization {
    let settings = await UNUserNotificationCenter.current().notificationSettings()
    return NotificationRequestMapping.authorization(from: settings.authorizationStatus)
  }

  public func requestAuthorization() async -> NotificationAuthorization {
    do {
      _ = try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
    } catch {
      let code = (error as NSError).code
      Self.logger.error("requestAuthorization failed: code \(code, privacy: .public)")
    }
    return await self.authorizationStatus()
  }

  public func replacePending(
    _ requests: [NotificationRequest]
  ) async throws(LocalNotificationError) -> NotificationScheduleReport {
    let center = UNUserNotificationCenter.current()
    self.attachmentFiles.reset()
    center.removeAllPendingNotificationRequests()
    var tally = NotificationScheduleTally()
    for request in requests.prefix(LocalNotificationLimits.maximumPendingCount) {
      await tally.record(self.add(request, to: center))
    }
    self.attachmentFiles.removeAll()
    let attachmentDomain = tally.firstAttachmentError?.domain ?? "-"
    let attachmentCode = tally.firstAttachmentError?.code ?? 0
    guard tally.failed == 0 else {
      let code = tally.firstAddError?.code ?? 0
      let total = tally.added + tally.failed
      Self.logger.error(
        """
        replacePending failed \(tally.failed, privacy: .public)/\(total, privacy: .public), \
        code \(code, privacy: .public), \
        attachment failed \(tally.attachmentFailed, privacy: .public), \
        attachment error \(attachmentDomain, privacy: .public) \(attachmentCode, privacy: .public)
        """
      )
      throw .scheduleFailed
    }
    if tally.attachmentFailed > 0 {
      Self.logger.error(
        """
        replacePending attachment failed \(tally.attachmentFailed, privacy: .public), \
        error \(attachmentDomain, privacy: .public) \(attachmentCode, privacy: .public)
        """
      )
    }
    Self.logger.info(
      """
      replacePending added \(tally.added, privacy: .public), \
      attachment failed \(tally.attachmentFailed, privacy: .public)
      """
    )
    return NotificationScheduleReport(addedCount: tally.added, attachmentFailedCount: tally.attachmentFailed)
  }

  /// 썸네일을 첨부해 add 하고, 첨부를 붙인 add 가 실패하면(파일이 사라짐 → 100) 첨부 없이 한 번 더 넣는다.
  /// 첨부를 준비하지 못하면(파일 쓰기·첨부 만들기 실패) 첨부 없이 넣는다. 결과 해석은 `NotificationAddOutcome`.
  private func add(
    _ request: NotificationRequest,
    to center: UNUserNotificationCenter
  ) async -> NotificationAddOutcome {
    guard let data = request.thumbnail else {
      let addError = await Self.addError(request, attachment: nil, to: center)
      return .withoutAttachment(preparationError: nil, addError: addError)
    }
    let attachment: UNNotificationAttachment
    do {
      let url = try self.attachmentFiles.write(data)
      attachment = try UNNotificationAttachment(identifier: NotificationRequestMapping.attachmentIdentifier, url: url)
    } catch {
      let addError = await Self.addError(request, attachment: nil, to: center)
      return .withoutAttachment(preparationError: error as NSError, addError: addError)
    }
    guard let attachedAddError = await Self.addError(request, attachment: attachment, to: center) else {
      return .withAttachment(attachedAddError: nil, retryAddError: nil)
    }
    let retryAddError = await Self.addError(request, attachment: nil, to: center)
    return .withAttachment(attachedAddError: attachedAddError, retryAddError: retryAddError)
  }

  /// add 한 번. 성공하면 nil.
  private static func addError(
    _ request: NotificationRequest,
    attachment: UNNotificationAttachment?,
    to center: UNUserNotificationCenter
  ) async -> NSError? {
    do {
      try await center.add(NotificationRequestMapping.request(for: request, attachment: attachment))
      return nil
    } catch {
      return error as NSError
    }
  }

  public func openedDDayIDs() -> AsyncStream<UUID> {
    self.relay.stream()
  }

  public func openSettings() async -> Bool {
    let opened = await Self.openNotificationSettings()
    Self.logger.info("openSettings opened \(opened, privacy: .public)")
    return opened
  }

  /// `UIApplication.openNotificationSettingsURLString`·`UIApplication.shared` 가 메인 액터 격리라 한 함수에 모은다.
  @MainActor
  private static func openNotificationSettings() async -> Bool {
    guard let url = URL(string: UIApplication.openNotificationSettingsURLString) else { return false }
    return await UIApplication.shared.open(url)
  }
}
