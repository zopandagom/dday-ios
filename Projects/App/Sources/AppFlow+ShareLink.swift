import Core
import DDayEditorFeature
import Foundation
import HomeFeature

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
extension AppFlow {
  /// App 루트의 `onOpenURL`: 공유 링크면 보류에 넣고 바로 처리를 시도한다.
  func shareLinkOpened(_ url: URL) {
    guard let result = DDayShareLink.read(url) else { return }
    let presentedContent = self.editor?.sharedContent
    self.shareLinkInboxReceived(result, presentedContent: presentedContent)
    self.drainShareLink()
  }

  /// 편집·폴더 관리·앱 정보 시트가 다 내려감 (각 시트의 `onDismiss`).
  func sheetDidDismiss() {
    self.drainShareLink()
  }

  /// 떠 있는 공유 링크 알림창 (루트 `.alert`). nil 이면 없음.
  var shareLinkAlert: ShareLinkAlert? {
    self.shareLinkInbox.alert
  }

  /// 공유 링크 알림창 바인딩의 set(false) ([확인]). 멱등.
  func shareLinkAlertDismissed() {
    self.shareLinkInboxAlertDismissed()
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
    guard case let .openEditor(content)? = self.shareLinkInboxNext(context) else { return }
    self.openEditor(.add, sharedContent: content)
  }
}
