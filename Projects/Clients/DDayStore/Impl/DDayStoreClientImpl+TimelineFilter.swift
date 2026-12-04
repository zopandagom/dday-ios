import Core
import DDayStoreInterface
import Foundation
import SwiftData

public extension DDayStoreClientImpl {
  /// 기념일 목록 보기 두 필드만 대입하고 save 한 번. 생성/수정 시각·id 를 쓰지 않는다 (보기 설정이라 `updatedAt` 그대로).
  /// 읽을 수 없는 행은 목록에 없으니 바꾸지 않고 `.notFound` (먼저 읽어 보고 쓴다).
  @concurrent
  func updateTimelineFilter(id: UUID, _ filter: DDayTimelineFilter) async throws(DDayStoreError) -> DDay {
    let context = try await self.makeContext()
    guard let record = try Self.fetchRecord(id: id, in: context, operation: "updateTimelineFilter") else {
      throw DDayStoreError.notFound
    }
    let folderIDs = try Self.readableFolderIDs(in: context, operation: "updateTimelineFilter")
    guard let dDay = DDayRecordMapping.dDay(
      from: record.fields,
      photo: DDayRecordMapping.photo(id: record.photoID, thumbnail: record.photoThumbnail),
      folderIDs: folderIDs,
      timelineFilter: filter
    ) else {
      throw DDayStoreError.notFound
    }
    record.timelineShowsHundredDays = filter.showsHundredDays
    record.timelineShowsAnniversaries = filter.showsAnniversaries
    // 실패하면 `save` 가 rollback 해 변경이 남지 않는다.
    try self.saveAndNotify(context, operation: "updateTimelineFilter")
    return dDay
  }
}
