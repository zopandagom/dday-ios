import Foundation

/// 받은 공유 링크를 열 수 없을 때의 알림창 종류 (docs/PRODUCT.md §2 "디데이 공유 링크"). App 이 루트 `.alert` 로 그린다.
/// 버튼은 [확인] 하나다 ([App Store 에서 업데이트] 는 없다).
public enum ShareLinkAlert: Hashable, Sendable {
  /// 형식이 틀렸거나 없는 날짜 (`DDayShareLinkResult.invalid`).
  case invalid
  /// 앱이 아는 것보다 새 형식 (`DDayShareLinkResult.newerVersion`).
  case newerVersion

  public var title: LocalizedStringResource {
    switch self {
    case .invalid: DDayEditorText.shareLinkInvalidTitle
    case .newerVersion: DDayEditorText.shareLinkNewerTitle
    }
  }

  public var message: LocalizedStringResource {
    switch self {
    case .invalid: DDayEditorText.shareLinkInvalidMessage
    case .newerVersion: DDayEditorText.shareLinkNewerMessage
    }
  }

  public var confirm: LocalizedStringResource { DDayEditorText.confirm }
}
