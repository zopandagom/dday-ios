import Core
import Foundation

/// 디데이 상세의 공유 (docs/PRODUCT.md §2 "디데이 상세"·"디데이 공유 링크").
///
/// - 툴바 [공유](`shareButtonTapped`)가 `isSharePresented` 를 켜고, View 가 그 상태로 SwiftUI 시트 안에 iOS 공유 시트
///   (`ShareSheet`, `UIActivityViewController`)를 띄운다. 보내는 것은 사용자가 고른 앱이다.
/// - 링크(`shareURL`)는 Core `DDayShareLink` 로 지금 디데이의 제목·스케줄만 담아 만든다 (사진·폴더·알림 설정·표시 설정은
///   담지 않는다). 공유 시트 미리보기 제목(`shareTitle`)도 같은 규칙으로 정리·자른 제목이고 이미지는 넣지 않는다.
///   앱이 스스로 거절할 링크(제목이 비었거나 지원 범위 밖 날짜로 저장된 옛 데이터)면 nil 이라 버튼을 숨긴다.
/// - `ShareLink` 대신 모델 상태로 띄우는 것은 사용자 결정이다: UIKit 이 직접 띄우는 공유 시트 위에서는 SwiftUI 표시(받은
///   공유 링크의 알림창 등)가 실패해 상태가 남는 것을 iOS 27 시뮬레이터에서 봤다. 상태가 모델에 있으면 App 이 공유 시트가
///   떠 있는 동안 받은 공유 링크를 보류하고 알림 탭을 무시할 수 있다.
/// - 닫힘은 둘로 받는다: 공유 시트 완료 핸들러(완료·취소)와 시트 바인딩 set(false)(끌어내림)의 `shareSheetDismissed()` 는
///   상태만 끄고, 시트가 다 내려간 뒤 `onDismiss` 의 `shareSheetDidDisappear()` 가 띄운 회차마다 한 번 `onShareDismissed` 를
///   부른다. App 은 그때 보류한 공유 링크를 처리한다 (공유 시트가 내려가는 중에 다른 시트를 띄우지 않게).
public extension DDayDetailModel {
  /// 공유할 링크 (지금 제목·스케줄만). 앱이 스스로 거절할 링크면 nil (툴바 [공유] 를 숨긴다).
  var shareURL: URL? {
    DDayShareLink.url(for: DDayShareContent(title: self.dDay.title, schedule: self.dDay.schedule))
  }

  /// 공유 시트 미리보기 제목: 링크에 담는 제목과 같다 (앞뒤 공백 정리, 200자까지). 비면 nil.
  var shareTitle: String? {
    DDayShareLink.sharingTitle(self.dDay.title)
  }

  /// 툴바 [공유] 를 누름: 공유 시트를 띄운다. 지워진 뒤·`shareURL == nil`·이미 떠 있을 때(두 번 탭)는 무시한다.
  func shareButtonTapped() {
    guard !self.isRemoved, !self.isSharePresented, self.shareURL != nil else { return }
    self.setSharePresented(true)
  }

  /// 공유 시트가 닫힘 (완료 핸들러의 완료·취소, 시트 바인딩 set(false) 의 끌어내림). 상태만 끈다 (콜백 없음, 멱등).
  /// 지워진 뒤에도 끈다 (I9).
  func shareSheetDismissed() {
    self.setSharePresented(false)
  }

  /// 공유 시트가 다 내려감 (시트 `onDismiss`). 상태를 끄고(바인딩보다 먼저 와도), 띄운 회차면 한 번만 `onShareDismissed` 를
  /// 부른다. 띄우지 않았거나 이미 받았으면 콜백 없음. 지워진 뒤에도 받는다 (I9).
  func shareSheetDidDisappear() {
    self.setSharePresented(false, disappeared: true)
  }
}
