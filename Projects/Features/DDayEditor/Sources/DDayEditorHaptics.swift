import SwiftUI

/// 편집 화면의 햅틱 (View 가 `sensoryFeedback` 으로 Model 상태 변화를 트리거로 쓴다). 순수 함수.
enum DDayEditorHaptics {
  /// 단계 바뀜: 저장 성공(`.saving` → `.finished`)은 성공, 삭제 성공(`.deleting` → `.finished`)은 묵직한 충격.
  /// 취소·버리기(`.editing` → `.finished`)와 실패(→ `.editing`)는 없다 (실패는 `alertChanged`).
  static func phaseChanged(
    from old: DDayEditorModel.Phase,
    to new: DDayEditorModel.Phase
  ) -> SensoryFeedback? {
    switch (old, new) {
    case (.saving, .finished): .success
    case (.deleting, .finished): .impact(weight: .medium)
    default: nil
    }
  }

  /// 알림창 표시 바뀜: 뜰 때 저장·삭제 실패는 오류, 원래 디데이가 없다는 물음은 경고. 닫힐 때는 없다.
  static func alertChanged(isPresented: Bool, alert: DDayEditorModel.Alert?) -> SensoryFeedback? {
    guard isPresented else { return nil }
    return switch alert {
    case .saveFailed, .deleteFailed: .error
    case .notFoundOnSave: .warning
    case nil: nil
    }
  }
}
