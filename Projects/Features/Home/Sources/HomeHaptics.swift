import SwiftUI

/// 홈의 햅틱 (View 가 `sensoryFeedback` 으로 Model 상태 변화를 트리거로 쓴다). 순수 함수.
enum HomeHaptics {
  /// 필터 바뀜: 칩을 골라 바뀌면 선택 햅틱. 고른 폴더가 목록에서 사라져(폴더 관리에서 지움) 전체로 돌아간 것은
  /// 사용자가 고른 것이 아니라서 없다 (폴더 삭제 햅틱과 겹치지 않게).
  /// - Parameter folderIDs: 바뀐 뒤의 폴더 목록 id (`HomeModel.folders`).
  static func filterChanged(from old: HomeFilter, to new: HomeFilter, folderIDs: [UUID]) -> SensoryFeedback? {
    guard old != new else { return nil }
    if case let .folder(id) = old, new == .all, !folderIDs.contains(id) {
      return nil
    }
    return .selection
  }

  /// 밀어서 삭제 실패 알림창이 뜨면 오류 햅틱.
  static func deleteFailedAlertChanged(isPresented: Bool) -> SensoryFeedback? {
    isPresented ? .error : nil
  }
}
