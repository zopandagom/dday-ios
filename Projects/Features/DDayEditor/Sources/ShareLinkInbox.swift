import Core
import Foundation

/// 받은 공유 링크를 보류했다가 처리하는 판단 (순수 값, Model 아님. docs/PRODUCT.md §2 "디데이 공유 링크").
/// App 이 이 값을 들고 링크가 올 때(`received`)와 막힘이 풀릴 수 있는 때(`next`)에 부르고, 돌려준 값대로 편집 시트를 연다.
///
/// - 보류는 하나뿐이다 (마지막 링크가 앞 것을 덮는다). 메모리에만 있고 저장하지 않는다.
/// - 첫 실행 안내·시트(편집·폴더 관리·앱 정보·상세 공유 시트)가 떠 있으면 보류한다. 정상 링크는 홈을 불러오는 중에도
///   보류한다(폴더 목록이 필요하다). 거절·새 버전은 홈 불러오기와 무관하게 알림창을 둔다. 홈 불러오기 실패는 막지 않는다.
/// - 공유 알림창(`alert`)은 그릴 값일 뿐 다음 링크를 막지 않는다: 알림창 표시가 실패해 값이 남아도 다음 링크는 처리된다
///   (영원히 막히지 않는다). 정상 링크를 꺼내 편집을 열 때 남은 알림창 값을 지운다.
/// - 같은 링크가 또 오면 버린다: 떠 있는 받은 편집과 같은 내용, 또는 떠 있는 알림창과 같은 판정 (다시 탭·중복 전달).
public struct ShareLinkInbox: Equatable, Sendable {
  /// 아직 처리하지 않은 받은 링크 (마지막 하나). 화면에 보이지 않는다.
  public private(set) var pending: DDayShareLinkResult?
  /// 떠 있는 공유 링크 알림창. nil 이면 없음.
  public private(set) var alert: ShareLinkAlert?

  /// 처리를 막는 화면 상태 (App 의 상태 값으로 만든다).
  public struct Context: Equatable, Sendable {
    public var isOnboardingPresented: Bool
    /// 편집·폴더 관리(폼 포함)·앱 정보 시트나 상세 공유 시트 중 하나가 떠 있음.
    public var isSheetPresented: Bool
    public var isHomeLoading: Bool

    public init(isOnboardingPresented: Bool, isSheetPresented: Bool, isHomeLoading: Bool) {
      self.isOnboardingPresented = isOnboardingPresented
      self.isSheetPresented = isSheetPresented
      self.isHomeLoading = isHomeLoading
    }
  }

  public enum Action: Equatable, Sendable {
    /// 받은 내용으로 추가 편집을 연다 (폴더는 미분류로 시작).
    case openEditor(DDayShareContent)
  }

  public init() {}

  /// 받은 링크. 떠 있는 받은 편집(`presentedContent`)과 같은 내용이거나 떠 있는 알림창과 같은 판정이면 버리고,
  /// 아니면 보류를 덮는다.
  public mutating func received(_ result: DDayShareLinkResult, presentedContent: DDayShareContent?) {
    switch result {
    case let .valid(content) where content == presentedContent:
      return
    case .invalid where self.alert == .invalid, .newerVersion where self.alert == .newerVersion:
      return
    default:
      self.pending = result
    }
  }

  /// 처리할 수 있으면 보류를 꺼낸다. 편집을 열어야 하면 `.openEditor`(남은 알림창 값을 지운다), 알림창이면 `alert` 를 두고 nil,
  /// 막혔거나 보류가 없으면 그대로 두고 nil.
  public mutating func next(_ context: Context) -> Action? {
    guard let pending = self.pending else { return nil }
    guard !context.isOnboardingPresented, !context.isSheetPresented else { return nil }
    if case .valid = pending, context.isHomeLoading {
      return nil
    }
    self.pending = nil
    switch pending {
    case let .valid(content):
      self.alert = nil
      return .openEditor(content)
    case .invalid:
      self.alert = .invalid
    case .newerVersion:
      self.alert = .newerVersion
    }
    return nil
  }

  /// 알림창 닫힘 (바인딩 set(false)). 멱등.
  public mutating func alertDismissed() {
    self.alert = nil
  }
}
