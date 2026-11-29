import Foundation

/// 요청 하나를 add 한 결과 (순수 값, 시스템 호출 없음, `@testable` 테스트). `LocalNotificationClientImpl.replacePending` 이 단계별 에러로 만든다.
struct NotificationAddOutcome: Equatable {
  /// 최종 add 에러. nil 이면 요청이 들어갔다.
  var addError: NSError?
  /// 첨부 단계(파일 쓰기·첨부 만들기·첨부를 붙인 add)에서 난 에러. 요청이 들어가지 않았으면 첨부 원인이 아닐 수 있다.
  var attachmentError: NSError?
  /// 썸네일이 있었는데 첨부 없이 들어갔다. 요청이 들어가지 않았으면 false.
  var droppedAttachment = false

  /// 첨부 없이 add 했다: 썸네일이 없거나(`preparationError` nil) 첨부를 준비하지 못했다(파일 쓰기·첨부 만들기 에러).
  static func withoutAttachment(preparationError: NSError?, addError: NSError?) -> Self {
    Self(
      addError: addError,
      attachmentError: preparationError,
      droppedAttachment: preparationError != nil && addError == nil
    )
  }

  /// 첨부를 붙여 add 했다. 실패하면(`attachedAddError`) 첨부 없이 한 번 더 넣었고 그 에러가 `retryAddError` 다.
  static func withAttachment(attachedAddError: NSError?, retryAddError: NSError?) -> Self {
    guard let attachedAddError else { return Self() }
    return Self(
      addError: retryAddError,
      attachmentError: attachedAddError,
      droppedAttachment: retryAddError == nil
    )
  }
}

/// `replacePending` 한 회차의 집계 (순수 값). 요청마다 `record` 한다.
/// - 들어간 요청은 `added`, 못 들어간 요청은 `failed` 로 센다.
/// - 첨부 없이 들어간 요청만 `attachmentFailed` 로 세고 그 첨부 에러만 `firstAttachmentError` 로 남긴다
///   (못 들어간 요청의 에러는 첨부 원인이 아닐 수 있어 추가 실패로만 본다).
struct NotificationScheduleTally: Equatable {
  private(set) var added = 0
  private(set) var failed = 0
  private(set) var attachmentFailed = 0
  private(set) var firstAddError: NSError?
  private(set) var firstAttachmentError: NSError?

  mutating func record(_ outcome: NotificationAddOutcome) {
    if let addError = outcome.addError {
      self.failed += 1
      self.firstAddError = self.firstAddError ?? addError
    } else {
      self.added += 1
    }
    if outcome.droppedAttachment {
      self.attachmentFailed += 1
      self.firstAttachmentError = self.firstAttachmentError ?? outcome.attachmentError
    }
  }
}
