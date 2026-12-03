import Core
import Foundation
import Testing
@testable import DDayEditorFeature

struct ShareLinkInboxTests {
  static let first = DDayShareContent(
    title: "우리 100일",
    schedule: DDaySchedule(date: .solar(EditorSample.day(2026, 3, 1)))
  )
  static let second = DDayShareContent(
    title: "엄마 생일",
    schedule: DDaySchedule(date: .solar(EditorSample.day(2027, 3, 14)), repeatRule: .yearly)
  )

  static let free = ShareLinkInbox.Context(isOnboardingPresented: false, isSheetPresented: false, isHomeLoading: false)
  static let onboarding = ShareLinkInbox.Context(
    isOnboardingPresented: true,
    isSheetPresented: false,
    isHomeLoading: false
  )
  static let sheet = ShareLinkInbox.Context(isOnboardingPresented: false, isSheetPresented: true, isHomeLoading: false)
  static let homeLoading = ShareLinkInbox.Context(
    isOnboardingPresented: false,
    isSheetPresented: false,
    isHomeLoading: true
  )

  @Test("보류가 없으면 아무것도 하지 않는다")
  func nothingPending() {
    var inbox = ShareLinkInbox()

    #expect(inbox.next(Self.free) == nil)
    #expect(inbox == ShareLinkInbox())
  }

  @Test("막힘이 없으면 정상 링크는 편집을 열고 보류를 비운다")
  func validOpensEditor() {
    var inbox = ShareLinkInbox()
    inbox.received(.valid(Self.first), presentedContent: nil)

    #expect(inbox.next(Self.free) == .openEditor(Self.first))
    #expect(inbox.pending == nil)
    #expect(inbox.alert == nil)
    #expect(inbox.next(Self.free) == nil)
  }

  @Test(
    "거절·새 버전은 알림창을 두고 편집을 열지 않는다",
    arguments: [
      (DDayShareLinkResult.invalid, ShareLinkAlert.invalid),
      (DDayShareLinkResult.newerVersion, ShareLinkAlert.newerVersion),
    ]
  )
  func rejectedShowsAlert(result: DDayShareLinkResult, alert: ShareLinkAlert) {
    var inbox = ShareLinkInbox()
    inbox.received(result, presentedContent: nil)

    #expect(inbox.next(Self.free) == nil)
    #expect(inbox.alert == alert)
    #expect(inbox.pending == nil)
  }

  @Test("첫 실행 안내·시트가 떠 있으면 보류하고, 풀리면 처리한다", arguments: [Self.onboarding, Self.sheet])
  func blockedHoldsUntilFree(blocked: ShareLinkInbox.Context) {
    for result in [DDayShareLinkResult.valid(Self.first), .invalid, .newerVersion] {
      var inbox = ShareLinkInbox()
      inbox.received(result, presentedContent: nil)

      #expect(inbox.next(blocked) == nil)
      #expect(inbox.pending == result)
      #expect(inbox.alert == nil)

      _ = inbox.next(Self.free)
      #expect(inbox.pending == nil)
    }
  }

  @Test("홈을 불러오는 중이면 정상 링크만 보류하고, 끝나면 연다")
  func homeLoadingHoldsOnlyValid() {
    var inbox = ShareLinkInbox()
    inbox.received(.valid(Self.first), presentedContent: nil)

    #expect(inbox.next(Self.homeLoading) == nil)
    #expect(inbox.pending == .valid(Self.first))
    #expect(inbox.next(Self.free) == .openEditor(Self.first))
  }

  @Test("거절·새 버전은 홈을 불러오는 중에도 알림창을 둔다")
  func homeLoadingDoesNotHoldRejected() {
    var inbox = ShareLinkInbox()
    inbox.received(.newerVersion, presentedContent: nil)

    #expect(inbox.next(Self.homeLoading) == nil)
    #expect(inbox.alert == .newerVersion)
    #expect(inbox.pending == nil)
  }

  @Test("막힌 동안 연달아 오면 마지막 하나만 남는다")
  func lastLinkWins() {
    var inbox = ShareLinkInbox()
    inbox.received(.valid(Self.first), presentedContent: nil)
    inbox.received(.invalid, presentedContent: nil)
    inbox.received(.valid(Self.second), presentedContent: nil)

    #expect(inbox.next(Self.sheet) == nil)
    #expect(inbox.next(Self.free) == .openEditor(Self.second))
    #expect(inbox.alert == nil)
  }

  @Test("떠 있는 받은 편집과 같은 내용은 버리고, 다른 내용은 보류한다")
  func sameContentAsPresentedIsDropped() {
    var inbox = ShareLinkInbox()
    inbox.received(.valid(Self.first), presentedContent: Self.first)
    #expect(inbox.pending == nil)

    inbox.received(.valid(Self.second), presentedContent: Self.first)
    #expect(inbox.pending == .valid(Self.second))
    // 편집 시트가 떠 있으니 보류, 닫힌 뒤 연다.
    #expect(inbox.next(Self.sheet) == nil)
    #expect(inbox.next(Self.free) == .openEditor(Self.second))
  }

  @Test("같은 내용이 와도 보류 중인 앞 링크는 지우지 않는다")
  func droppedDuplicateKeepsPending() {
    var inbox = ShareLinkInbox()
    inbox.received(.valid(Self.second), presentedContent: Self.first)
    inbox.received(.valid(Self.first), presentedContent: Self.first)

    #expect(inbox.pending == .valid(Self.second))
  }

  @Test(
    "알림창이 떠 있을 때 같은 판정은 버린다",
    arguments: [DDayShareLinkResult.invalid, .newerVersion]
  )
  func sameAlertIsDropped(result: DDayShareLinkResult) {
    var inbox = ShareLinkInbox()
    inbox.received(result, presentedContent: nil)
    _ = inbox.next(Self.free)
    let shown = inbox.alert

    inbox.received(result, presentedContent: nil)

    #expect(inbox.pending == nil)
    #expect(inbox.alert == shown)
    #expect(inbox.next(Self.free) == nil)
  }

  @Test("알림창이 떠 있을 때 정상 링크는 편집을 열고 알림창 값을 지운다")
  func validWhileAlertOpensEditor() {
    var inbox = ShareLinkInbox()
    inbox.received(.invalid, presentedContent: nil)
    _ = inbox.next(Self.free)

    inbox.received(.valid(Self.first), presentedContent: nil)

    #expect(inbox.next(Self.free) == .openEditor(Self.first))
    #expect(inbox.alert == nil)
  }

  @Test("알림창이 떠 있을 때 다른 판정은 알림창을 바꾼다")
  func otherRejectionReplacesAlert() {
    var inbox = ShareLinkInbox()
    inbox.received(.invalid, presentedContent: nil)
    _ = inbox.next(Self.free)

    inbox.received(.newerVersion, presentedContent: nil)

    #expect(inbox.next(Self.free) == nil)
    #expect(inbox.alert == .newerVersion)
  }

  @Test("알림창이 떠 있고 시트가 막고 있으면 다른 결과는 보류한다")
  func alertAndSheetHolds() {
    var inbox = ShareLinkInbox()
    inbox.received(.invalid, presentedContent: nil)
    _ = inbox.next(Self.free)

    inbox.received(.valid(Self.first), presentedContent: nil)

    #expect(inbox.next(Self.sheet) == nil)
    #expect(inbox.pending == .valid(Self.first))
    #expect(inbox.alert == .invalid)
  }

  @Test("알림창 값이 남아도(닫힘이 오지 않아도) 다음 정상 링크는 열린다")
  func staleAlertNeverBlocks() {
    var inbox = ShareLinkInbox()
    inbox.received(.newerVersion, presentedContent: nil)
    _ = inbox.next(Self.free)

    inbox.received(.valid(Self.second), presentedContent: nil)

    #expect(inbox.next(Self.free) == .openEditor(Self.second))
  }

  @Test("알림창 닫힘은 멱등이고, 닫힌 뒤 같은 판정은 다시 알림창을 둔다")
  func alertDismissedIsIdempotent() {
    var inbox = ShareLinkInbox()
    inbox.received(.invalid, presentedContent: nil)
    _ = inbox.next(Self.free)

    inbox.alertDismissed()
    inbox.alertDismissed()
    #expect(inbox.alert == nil)

    inbox.received(.invalid, presentedContent: nil)
    #expect(inbox.next(Self.free) == nil)
    #expect(inbox.alert == .invalid)
  }
}

extension ShareLinkInboxTests {
  // MARK: - 받은 편집 시트가 나타났는지 확인

  /// 보류에서 꺼내 편집을 연 것처럼 세션 id 를 붙인다 (App 의 `drainShareLink` → `openEditor` → `editorOpened`).
  private static func openNext(_ inbox: inout ShareLinkInbox, expecting content: DDayShareContent) -> UUID {
    let action = inbox.next(Self.free)
    #expect(action == .openEditor(content))
    let sessionID = UUID()
    inbox.editorOpened(sessionID: sessionID, content: content)
    return sessionID
  }

  @Test("연 뒤 나타나면 시간 초과는 아무것도 하지 않는다")
  func appearedThenTimeoutIsNoop() {
    var inbox = ShareLinkInbox()
    inbox.received(.valid(Self.first), presentedContent: nil)
    let sessionID = Self.openNext(&inbox, expecting: Self.first)
    #expect(inbox.unconfirmed == .init(sessionID: sessionID, content: Self.first))

    inbox.editorAppeared(sessionID: sessionID)

    let shouldClose = inbox.appearanceTimedOut(sessionID: sessionID, isSessionPresented: true)

    #expect(shouldClose == false)
    #expect(inbox.pending == nil)
    #expect(inbox.unconfirmed == nil)
  }

  @Test("연 뒤 나타나지 않으면 세션을 닫게 하고 같은 내용을 다시 보류한다")
  func timeoutRequeuesOnce() {
    var inbox = ShareLinkInbox()
    inbox.received(.valid(Self.first), presentedContent: nil)
    let sessionID = Self.openNext(&inbox, expecting: Self.first)

    let shouldClose = inbox.appearanceTimedOut(sessionID: sessionID, isSessionPresented: true)

    #expect(shouldClose)
    #expect(inbox.pending == .valid(Self.first))
    #expect(inbox.unconfirmed == nil)
    let nextAction = inbox.next(Self.free)
    #expect(nextAction == .openEditor(Self.first))
  }

  @Test("다시 연 것도 나타나지 않으면 세션을 닫게 하고 더 시도하지 않는다")
  func secondTimeoutGivesUp() {
    var inbox = ShareLinkInbox()
    inbox.received(.valid(Self.first), presentedContent: nil)
    let firstID = Self.openNext(&inbox, expecting: Self.first)
    _ = inbox.appearanceTimedOut(sessionID: firstID, isSessionPresented: true)
    let secondID = Self.openNext(&inbox, expecting: Self.first)

    let shouldClose = inbox.appearanceTimedOut(sessionID: secondID, isSessionPresented: true)

    #expect(shouldClose)
    #expect(inbox.pending == nil)
    #expect(inbox.unconfirmed == nil)
    let nextAction = inbox.next(Self.free)
    #expect(nextAction == nil)
  }

  @Test("포기한 뒤 같은 링크를 다시 받으면 다시 한 번 시도한다")
  func receivingAgainRestoresRetry() {
    var inbox = ShareLinkInbox()
    inbox.received(.valid(Self.first), presentedContent: nil)
    let firstID = Self.openNext(&inbox, expecting: Self.first)
    _ = inbox.appearanceTimedOut(sessionID: firstID, isSessionPresented: true)
    let secondID = Self.openNext(&inbox, expecting: Self.first)
    _ = inbox.appearanceTimedOut(sessionID: secondID, isSessionPresented: true)

    inbox.received(.valid(Self.first), presentedContent: nil)
    let thirdID = Self.openNext(&inbox, expecting: Self.first)

    let shouldClose = inbox.appearanceTimedOut(sessionID: thirdID, isSessionPresented: true)

    #expect(shouldClose)
    #expect(inbox.pending == .valid(Self.first))
  }

  @Test("시간 초과 때 더 새 링크가 보류돼 있으면 그것을 두고 앞 링크는 다시 열지 않는다")
  func timeoutKeepsNewerPending() {
    var inbox = ShareLinkInbox()
    inbox.received(.valid(Self.first), presentedContent: nil)
    let sessionID = Self.openNext(&inbox, expecting: Self.first)
    inbox.received(.valid(Self.second), presentedContent: Self.first)

    let shouldClose = inbox.appearanceTimedOut(sessionID: sessionID, isSessionPresented: true)

    #expect(shouldClose)
    #expect(inbox.pending == .valid(Self.second))
    let nextAction = inbox.next(Self.free)
    #expect(nextAction == .openEditor(Self.second))
  }

  @Test("기다리는 세션이 아닌 시간 초과(늦은 Task)는 아무것도 바꾸지 않는다")
  func timeoutForOtherSessionIsIgnored() {
    var inbox = ShareLinkInbox()
    inbox.received(.valid(Self.first), presentedContent: nil)
    let sessionID = Self.openNext(&inbox, expecting: Self.first)
    let before = inbox

    let shouldClose = inbox.appearanceTimedOut(sessionID: UUID(), isSessionPresented: true)

    #expect(shouldClose == false)
    #expect(inbox == before)
    #expect(inbox.unconfirmed?.sessionID == sessionID)
  }

  @Test("그 세션이 이미 닫혔으면 기다림만 끝내고 다시 열지 않는다")
  func timeoutAfterSessionClosedOnlyClears() {
    var inbox = ShareLinkInbox()
    inbox.received(.valid(Self.first), presentedContent: nil)
    let sessionID = Self.openNext(&inbox, expecting: Self.first)

    let shouldClose = inbox.appearanceTimedOut(sessionID: sessionID, isSessionPresented: false)

    #expect(shouldClose == false)
    #expect(inbox.unconfirmed == nil)
    #expect(inbox.pending == nil)
  }

  @Test("나타남은 다른 세션이면 무시하고 같은 세션이면 멱등이다")
  func appearedIsIdempotent() {
    var inbox = ShareLinkInbox()
    inbox.received(.valid(Self.first), presentedContent: nil)
    let sessionID = Self.openNext(&inbox, expecting: Self.first)

    inbox.editorAppeared(sessionID: UUID())
    #expect(inbox.unconfirmed?.sessionID == sessionID)

    inbox.editorAppeared(sessionID: sessionID)
    let afterFirst = inbox
    inbox.editorAppeared(sessionID: sessionID)
    #expect(inbox == afterFirst)
    #expect(inbox.unconfirmed == nil)
  }

  @Test("다시 연 편집이 나타나면 같은 내용을 새로 열 때 다시 한 번 시도한다")
  func appearingRestoresRetry() {
    var inbox = ShareLinkInbox()
    inbox.received(.valid(Self.first), presentedContent: nil)
    let firstID = Self.openNext(&inbox, expecting: Self.first)
    _ = inbox.appearanceTimedOut(sessionID: firstID, isSessionPresented: true)
    let secondID = Self.openNext(&inbox, expecting: Self.first)
    inbox.editorAppeared(sessionID: secondID)

    // `received` 도 예산을 되살리므로 받지 않고 바로 열어 나타남만의 효과를 본다.
    let thirdID = UUID()
    inbox.editorOpened(sessionID: thirdID, content: Self.first)

    let shouldClose = inbox.appearanceTimedOut(sessionID: thirdID, isSessionPresented: true)

    #expect(shouldClose)
    #expect(inbox.pending == .valid(Self.first))
  }
}
