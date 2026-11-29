import Foundation
import Testing
@testable import LocalNotificationImpl

struct NotificationScheduleTallyTests {
  private let writeError = NSError(domain: NSCocoaErrorDomain, code: 513)
  private let attachmentError = NSError(domain: "UNErrorDomain", code: 101)
  private let attachedAddError = NSError(domain: "UNErrorDomain", code: 100)
  private let addError = NSError(domain: "UNErrorDomain", code: 1)

  // MARK: - 요청 하나의 결과

  @Test("썸네일 없이 들어감: 추가 성공, 첨부 실패 아님")
  func noThumbnailAdded() {
    let outcome = NotificationAddOutcome.withoutAttachment(preparationError: nil, addError: nil)
    #expect(outcome == NotificationAddOutcome())
  }

  @Test("썸네일 없이 add 실패: 추가 실패, 첨부 실패 아님")
  func noThumbnailFailed() {
    let outcome = NotificationAddOutcome.withoutAttachment(preparationError: nil, addError: self.addError)
    #expect(outcome == NotificationAddOutcome(addError: self.addError, attachmentError: nil, droppedAttachment: false))
  }

  @Test("첨부를 붙여 들어감: 추가 성공, 첨부 실패 아님")
  func attachedAdded() {
    let outcome = NotificationAddOutcome.withAttachment(attachedAddError: nil, retryAddError: nil)
    #expect(outcome == NotificationAddOutcome())
  }

  @Test("첨부 준비 실패 뒤 첨부 없이 들어감: 첨부 실패, 그 에러를 남김")
  func preparationFailedThenAdded() {
    let outcome = NotificationAddOutcome.withoutAttachment(preparationError: self.attachmentError, addError: nil)
    #expect(outcome.addError == nil)
    #expect(outcome.droppedAttachment)
    #expect(outcome.attachmentError == self.attachmentError)
  }

  @Test("첨부 준비 실패 뒤 첨부 없이 넣기도 실패: 추가 실패, 첨부 실패로 세지 않음")
  func preparationFailedThenFailed() {
    let outcome = NotificationAddOutcome.withoutAttachment(preparationError: self.writeError, addError: self.addError)
    #expect(outcome.addError == self.addError)
    #expect(!outcome.droppedAttachment)
  }

  @Test("첨부 add 실패 뒤 다시 넣기 성공: 첨부 실패, 첨부 add 에러를 남김")
  func attachedFailedThenRetried() {
    let outcome = NotificationAddOutcome.withAttachment(attachedAddError: self.attachedAddError, retryAddError: nil)
    #expect(outcome.addError == nil)
    #expect(outcome.droppedAttachment)
    #expect(outcome.attachmentError == self.attachedAddError)
  }

  @Test("첨부 add 실패 뒤 다시 넣기도 실패: 추가 실패(다시 넣기 에러), 첨부 실패로 세지 않음")
  func attachedFailedThenRetryFailed() {
    let outcome = NotificationAddOutcome.withAttachment(
      attachedAddError: self.attachedAddError,
      retryAddError: self.addError
    )
    #expect(outcome.addError == self.addError)
    #expect(!outcome.droppedAttachment)
  }

  // MARK: - 회차 집계

  @Test("집계: 들어간 수·못 들어간 수·첨부 실패 수를 센다")
  func countsOutcomes() {
    var tally = NotificationScheduleTally()
    tally.record(.withAttachment(attachedAddError: nil, retryAddError: nil))
    tally.record(.withoutAttachment(preparationError: nil, addError: nil))
    tally.record(.withoutAttachment(preparationError: self.attachmentError, addError: nil))
    tally.record(.withAttachment(attachedAddError: self.attachedAddError, retryAddError: nil))
    tally.record(.withAttachment(attachedAddError: self.attachedAddError, retryAddError: self.addError))
    #expect(tally.added == 4)
    #expect(tally.failed == 1)
    #expect(tally.attachmentFailed == 2)
    #expect(tally.firstAddError == self.addError)
    #expect(tally.firstAttachmentError == self.attachmentError)
  }

  @Test("집계: 못 들어간 요청의 첨부 단계 에러는 첨부 에러로 남기지 않는다")
  func ignoresAttachmentErrorOfFailedRequest() {
    var tally = NotificationScheduleTally()
    tally.record(.withAttachment(attachedAddError: self.attachedAddError, retryAddError: self.addError))
    tally.record(.withoutAttachment(preparationError: self.writeError, addError: self.addError))
    #expect(tally.attachmentFailed == 0)
    #expect(tally.firstAttachmentError == nil)
    #expect(tally.failed == 2)

    tally.record(.withoutAttachment(preparationError: self.attachmentError, addError: nil))
    #expect(tally.attachmentFailed == 1)
    #expect(tally.firstAttachmentError == self.attachmentError)
  }

  @Test("집계: 처음 난 에러를 남긴다")
  func keepsFirstErrors() {
    var tally = NotificationScheduleTally()
    let laterAddError = NSError(domain: "UNErrorDomain", code: 2)
    tally.record(.withoutAttachment(preparationError: nil, addError: self.addError))
    tally.record(.withoutAttachment(preparationError: nil, addError: laterAddError))
    tally.record(.withAttachment(attachedAddError: self.attachedAddError, retryAddError: nil))
    tally.record(.withoutAttachment(preparationError: self.attachmentError, addError: nil))
    #expect(tally.firstAddError == self.addError)
    #expect(tally.firstAttachmentError == self.attachedAddError)
  }

  @Test("빈 회차: 모두 0, 에러 없음")
  func emptyPass() {
    let tally = NotificationScheduleTally()
    #expect(tally == NotificationScheduleTally())
    #expect(tally.added == 0 && tally.failed == 0 && tally.attachmentFailed == 0)
  }
}
