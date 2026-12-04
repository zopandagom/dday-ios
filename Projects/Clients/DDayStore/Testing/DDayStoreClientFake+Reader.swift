import Core
import DDayStoreInterface
import Foundation

/// 위젯용 읽기 전용 입구. 같은 상태를 쓴다 (기본 폴더를 만들지 않는 것도 Fake 본체와 같다).
/// `failNextCall` 은 다른 메서드처럼 처음에 던진다. `isMigrationFailed()` 는 던지지 않아 `failNextCall` 을 쓰지 않는다.
extension DDayStoreClientFake: DDayStoreReader {
  /// `isMigrationFailed()` 가 돌려줄 값 (앱 이전 실패 표시 흉내). 기본 false.
  public var migrationFailed: Bool {
    get { self.state.withLock { $0.migrationFailed } }
    set { self.state.withLock { $0.migrationFailed = newValue } }
  }

  /// `fetchAll()` 과 같은 순서·같은 값이되 사진은 nil.
  public func fetchAllWithoutPhotos() async throws(DDayStoreError) -> [DDay] {
    try await self.fetchAll().map(Self.withoutPhoto)
  }

  /// 저장된 썸네일 (사진이 없으면 nil). 없는 id `.notFound`.
  public func fetchThumbnail(id: UUID) async throws(DDayStoreError) -> Data? {
    try self.state.withLock { (locked: inout State) throws(DDayStoreError) -> Data? in
      try Self.takeNextError(&locked)
      guard let dDay = locked.dDays[id] else { throw DDayStoreError.notFound }
      return dDay.photo?.thumbnail
    }
  }

  public func isMigrationFailed() async -> Bool {
    self.migrationFailed
  }

  /// photo 만 nil 로 바꾼 값 (그 밖의 필드는 그대로).
  private static func withoutPhoto(_ dDay: DDay) -> DDay {
    DDay(
      id: dDay.id,
      title: dDay.title,
      schedule: dDay.schedule,
      reminder: dDay.reminder,
      createdAt: dDay.createdAt,
      updatedAt: dDay.updatedAt,
      photo: nil,
      folderID: dDay.folderID,
      showsAge: dDay.showsAge,
      timelineFilter: dDay.timelineFilter
    )
  }
}
