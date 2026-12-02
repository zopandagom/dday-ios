import Core
import DDayStoreInterface
import Foundation

public extension DDayStoreClientFake {
  /// Impl 과 같은 규칙: 기념일 목록 보기만 바꾸고 다른 필드·시각은 그대로, id·시각을 쓰지 않는다.
  /// `failNextCall` 의 `.saveFailed` 는 `.notFound` 판정 뒤(저장 직전)에, 그 밖의 에러는 처음에 던진다.
  /// 반환은 `fetchAll` 처럼 폴더를 정규화한 값이다.
  func updateTimelineFilter(id: UUID, _ filter: DDayTimelineFilter) async throws(DDayStoreError) -> DDay {
    try self.state.withLock { (locked: inout State) throws(DDayStoreError) -> DDay in
      let injected = try Self.takeErrorBeforeSave(&locked)
      guard let existing = locked.dDays[id] else { throw DDayStoreError.notFound }
      if let injected {
        throw injected
      }
      let dDay = DDay(
        id: existing.id,
        title: existing.title,
        schedule: existing.schedule,
        reminder: existing.reminder,
        createdAt: existing.createdAt,
        updatedAt: existing.updatedAt,
        photo: existing.photo,
        folderID: existing.folderID,
        showsAge: existing.showsAge,
        timelineFilter: filter
      )
      locked.dDays[id] = dDay
      return Self.normalizingFolder(dDay, folderIDs: Set(locked.folders.map(\.id)))
    }
  }
}
