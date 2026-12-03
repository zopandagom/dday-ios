import Core
import DDayEditorFeature
import Foundation
import HomeFeature
import Observation

// 받은 디데이 공유 링크 (docs/PRODUCT.md §2 "디데이 공유 링크"). `AppFlow` 가 길어져(file_length) 나눠 둔다.
//
// - App 루트 `onOpenURL` 이 받은 URL 을 Core `DDayShareLink.read` 로 읽는다. 공유 링크 주소가 아니면(nil) 아무것도 하지 않는다
//   (보류도 지우지 않는다). 유니버설 링크(https)와 앱 전용 주소(`zopandagom-dday://share#…`)가 같은 길로 온다.
// - 보류·처리 판단은 Feature 의 순수 값 `ShareLinkInbox` 가 하고 여기서는 돌려준 값대로 편집을 열기만 한다.
//   막는 것: 첫 실행 안내, 편집·폴더 관리·앱 정보 시트, 상세 공유 시트(모델의 `isSharePresented`), 정상 링크면 홈 불러오는 중.
//   공유 알림창과 일시 표시(팝오버·다른 알림창·메뉴)는 막지 않는다 (SwiftUI 가 내리고 새 표시를 띄운다).
// - 막힘이 풀릴 수 있는 때마다 `drainShareLink()` 를 부른다: 링크를 받음, 세 시트의 `onDismiss`(`sheetDidDismiss`),
//   상세 공유 시트가 다 내려감(상세 모델의 `onShareDismissed`), 알림창 닫힘, 첫 실행 안내 끝, 홈 불러오기 끝.
//   시트는 바인딩 set 이 아니라 다 내려간 뒤(`onDismiss`) 풀어 내려가는 시트 위에 새 시트를 띄우지 않는다.
// - 정상 링크는 받은 값으로 추가 편집을 연다 (폴더 미분류, 저장은 사용자가 [저장] 해야). 저장 결과는 기존 `editorFinished` 다.
// - 회복 (PR #32 CI F1): 받은 링크로 연 편집은 시트 내용이 실제로 나타났는지(`editorSheetAppeared`) 확인한다.
//   `ShareLinkInbox.appearanceTimeout`(3초) 안에 나타나지 않으면 SwiftUI 가 표시를 버린 것으로 보고 세션을 저장 없이 닫아
//   `editor`·편집 표시 상태가 남아 [+]·시트·이후 링크·알림 탭이 막히는 일을 없애고, 같은 내용을 한 번만 다시 연다.
//   예외: 이때는 `onDismiss` 를 기다리지 않고 같은 차례에 drain 한다. 시트가 늦게 떠 있었다면(느린 기기) SwiftUI 가
//   그 시트를 내리면서 새 시트를 띄운다 (내려가는 시트 위에 띄우지 않는다는 위 원칙의 예외, 최악이면 새 시트도 버려진다).
// - 보류 상태는 `ShareLinkState` 가 갖고 `ShareLinkInbox` 의 같은 이름 메서드로만 바꾼다 (범용 변경 통로를 두지 않는다).
/// 받은 공유 링크의 보류·알림창·받은 편집 기다림. `AppFlow` 가 하나 갖고(`shareLinks`) 아래 확장만 부른다.
/// 상태는 `ShareLinkInbox` 의 같은 이름 이벤트로만 바뀐다 (`AppFlow.swift` 의 파일 길이 때문에 따로 둔 보관 객체).
@MainActor
@Observable
final class ShareLinkState {
  private(set) var inbox = ShareLinkInbox()

  func received(_ result: DDayShareLinkResult, presentedContent: DDayShareContent?) {
    self.inbox.received(result, presentedContent: presentedContent)
  }

  func alertDismissed() {
    self.inbox.alertDismissed()
  }

  func next(_ context: ShareLinkInbox.Context) -> ShareLinkInbox.Action? {
    self.inbox.next(context)
  }

  func editorOpened(sessionID: UUID, content: DDayShareContent) {
    self.inbox.editorOpened(sessionID: sessionID, content: content)
  }

  func editorAppeared(sessionID: UUID) {
    self.inbox.editorAppeared(sessionID: sessionID)
  }

  func appearanceTimedOut(sessionID: UUID, isSessionPresented: Bool) -> Bool {
    self.inbox.appearanceTimedOut(sessionID: sessionID, isSessionPresented: isSessionPresented)
  }
}

extension AppFlow {
  /// App 루트의 `onOpenURL`: 공유 링크면 보류에 넣고 바로 처리를 시도한다.
  func shareLinkOpened(_ url: URL) {
    guard let result = DDayShareLink.read(url) else { return }
    let presentedContent = self.editor?.sharedContent
    self.shareLinks.received(result, presentedContent: presentedContent)
    self.drainShareLink()
  }

  /// 편집·폴더 관리·앱 정보 시트가 다 내려감 (각 시트의 `onDismiss`).
  func sheetDidDismiss() {
    self.drainShareLink()
  }

  /// 떠 있는 공유 링크 알림창 (루트 `.alert`). nil 이면 없음.
  var shareLinkAlert: ShareLinkAlert? {
    self.shareLinks.inbox.alert
  }

  /// 공유 링크 알림창 바인딩의 set(false) ([확인]). 멱등.
  func shareLinkAlertDismissed() {
    self.shareLinks.alertDismissed()
    self.drainShareLink()
  }

  /// 처리할 수 있으면 보류한 공유 링크를 처리한다 (정상이면 추가 편집 열기, 거절·새 버전이면 알림창 값).
  func drainShareLink() {
    let isHomeLoading = self.homeModel.content == .loading
    let context = ShareLinkInbox.Context(
      isOnboardingPresented: self.onboarding != nil,
      isSheetPresented: self.editor != nil || self.folderManager != nil || self.isInfoPresented
        || self.detail?.model.isSharePresented == true,
      isHomeLoading: isHomeLoading
    )
    guard case let .openEditor(content)? = self.shareLinks.next(context) else { return }
    self.openEditor(.add, sharedContent: content)
    guard let session = self.editor, session.sharedContent == content else { return }
    let sessionID = session.id
    self.shareLinks.editorOpened(sessionID: sessionID, content: content)
    Task { [weak self] in
      try? await Task.sleep(for: ShareLinkInbox.appearanceTimeout)
      self?.sharedEditorAppearanceTimedOut(sessionID: sessionID)
    }
  }

  /// 편집 시트 내용의 `onAppear`: 받은 편집이 실제로 떴음. 받은 편집이 아니거나 이미 확인했으면 아무것도 하지 않는다.
  func editorSheetAppeared(_ sessionID: UUID) {
    self.shareLinks.editorAppeared(sessionID: sessionID)
  }

  /// 받은 편집을 연 뒤 `ShareLinkInbox.appearanceTimeout` 이 지남. 아직 나타나지 않았고 떠 있는 세션이면 닫고
  /// (시트가 뜨지 않았으니 `onDismiss` 가 오지 않는다) 바로 drain 해 같은 내용(한 번만) 또는 더 새 링크를 연다.
  private func sharedEditorAppearanceTimedOut(sessionID: UUID) {
    let isSessionPresented = self.editor?.id == sessionID
    let shouldClose = self.shareLinks.appearanceTimedOut(sessionID: sessionID, isSessionPresented: isSessionPresented)
    guard shouldClose else { return }
    self.editorSheetDismissed()
    self.drainShareLink()
  }
}
