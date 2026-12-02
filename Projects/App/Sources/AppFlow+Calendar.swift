import CalendarFeature
import Core
import Foundation
import HomeFeature

// 달력 [이 날 추가]. `AppFlow` 가 길어져(file_length) 나눠 둔다 (흐름 설명은 `AppFlow` 머리 주석 "달력").
extension AppFlow {
  /// 달력 [이 날 추가] (`CalendarModel` 의 `onAddTapped`): 홈 [+] 와 같은 추가 편집을 그 날짜로 연다.
  /// 그 달력 세션이 떠 있고 상세가 위에 없을 때만 연다 (달력이 닫힌 뒤·다른 세션의 늦은 콜백, 상세에 가려진 버튼은 무시).
  /// 편집 열기 판단(이미 떠 있음·시트·첫 실행 안내)은 `openEditor` 그대로다. 저장 결과는 `editorFinished` 로 홈·달력에 간다.
  func calendarAddTapped(day: CalendarDay, folderID: UUID?, sessionID: UUID) {
    guard self.calendar?.id == sessionID, self.detail == nil else { return }
    self.openEditor(.add, defaultFolderID: folderID, initialDate: day)
  }
}

extension CalendarFilter {
  /// 홈 칩을 달력 칩으로 (같은 뜻). 달력을 열 때 한 번만 쓰고 거꾸로는 바꾸지 않는다 (달력 칩은 홈에 영향이 없다).
  init(_ filter: HomeFilter) {
    switch filter {
    case .all: self = .all
    case let .folder(id): self = .folder(id)
    case .unfiled: self = .unfiled
    }
  }
}
