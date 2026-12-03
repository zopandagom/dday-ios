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
