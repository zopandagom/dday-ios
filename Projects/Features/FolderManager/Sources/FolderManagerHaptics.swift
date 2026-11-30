import SwiftUI

/// 폴더 관리 화면·폼의 햅틱 (View 가 `sensoryFeedback` 으로 Model 상태 변화를 트리거로 쓴다). 순수 함수.
enum FolderManagerHaptics {
  /// 관리 목록 단계 바뀜: 삭제가 실패 알림 없이 끝나면(`.deleting` → `.idle`) 묵직한 충격. 순서 저장은 없다
  /// (끌어 옮길 때 시스템 목록이 이미 반응한다). 실패는 `alertPresented`.
  static func managerPhaseChanged(
    from old: FolderManagerModel.Phase,
    to new: FolderManagerModel.Phase,
    isAlertPresented: Bool
  ) -> SensoryFeedback? {
    guard case .deleting = old, new == .idle, !isAlertPresented else { return nil }
    return .impact(weight: .medium)
  }

  /// 폼 단계 바뀜: 저장 성공(`.saving` → `.finished`)은 성공. 실패(→ `.editing`)는 `alertPresented`.
  static func formPhaseChanged(from old: FolderFormModel.Phase, to new: FolderFormModel.Phase) -> SensoryFeedback? {
    old == .saving && new == .finished ? .success : nil
  }

  /// 실패 알림창이 뜸 (관리 목록의 순서·삭제 실패, 폼 저장 실패).
  static func alertPresented(_ isPresented: Bool) -> SensoryFeedback? {
    isPresented ? .error : nil
  }
}
