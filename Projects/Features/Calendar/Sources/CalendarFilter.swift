import DDayStoreInterface
import Foundation

/// 달력 칩 필터. 뜻은 홈 필터와 같다 (Feature 끼리 의존하지 않아 따로 두고, 홈 → 달력 변환은 App 이 한다).
public enum CalendarFilter: Hashable, Sendable {
  case all
  case folder(UUID)
  /// 폴더 없음, 또는 지금 폴더 목록에 없는 폴더를 가리킴.
  case unfiled

  /// 필터에 맞는 디데이 (순서 그대로, 순수 함수).
  /// `.folder(id)` 는 그 폴더의 디데이, `.unfiled` 는 폴더가 없거나 `folders` 에 없는 폴더를 가리키는 디데이.
  static func dDays(_ dDays: [DDay], matching filter: CalendarFilter, folders: [DDayFolder]) -> [DDay] {
    switch filter {
    case .all:
      return dDays
    case let .folder(id):
      return dDays.filter { $0.folderID == id }
    case .unfiled:
      let folderIDs = Set(folders.map(\.id))
      return dDays.filter { dDay in
        guard let folderID = dDay.folderID else { return true }
        return !folderIDs.contains(folderID)
      }
    }
  }
}
