import Core
import DDayStoreInterface
import Foundation
import SwiftData

/// 사진 압축본 읽기와 사진 행 쓰기 (`add`·`update`·`delete` 가 같은 컨텍스트에서 쓴다).
public extension DDayStoreClientImpl {
  @concurrent
  func fetchPhoto(id: UUID) async throws(DDayStoreError) -> Data? {
    let context = try await self.makeContext()
    // 디데이 행을 먼저 찾는다: 짝 없는 고아 압축본은 여기서 `.notFound` 가 되어 읽히지 않는다.
    guard let record = try Self.fetchRecord(id: id, in: context, operation: "fetchPhoto") else {
      throw DDayStoreError.notFound
    }
    guard let photoID = record.photoID else { return nil }
    guard let photoRecord = try Self.fetchPhotoRecord(dDayID: id, in: context, operation: "fetchPhoto") else {
      Self.logger.error("DDayStore fetchPhoto photo row missing")
      return nil
    }
    guard photoRecord.photoID == photoID else {
      Self.logger.error("DDayStore fetchPhoto photo id mismatch")
      return nil
    }
    return photoRecord.imageData
  }
}

extension DDayStoreClientImpl {
  static func fetchPhotoRecord(
    dDayID: UUID,
    in context: ModelContext,
    operation: String
  ) throws(DDayStoreError) -> DDayPhotoRecord? {
    var descriptor = FetchDescriptor<DDayPhotoRecord>(predicate: #Predicate { $0.dDayID == dDayID })
    descriptor.fetchLimit = 1
    do {
      return try context.fetch(descriptor).first
    } catch {
      self.logFailure(operation, error)
      throw DDayStoreError.loadFailed
    }
  }

  /// 썸네일·사진 id 를 디데이 행에, 압축본을 압축본 행에 쓴다 (저장은 부른 쪽의 save 한 번).
  /// 압축본 행은 `dDayID` 로 조회해 있으면 고치고 없으면 넣는다 (unique 의 조용한 upsert 에 기대지 않는다).
  static func writePhoto(
    _ cardPhoto: CardPhoto,
    photoID: UUID,
    to record: DDayRecord,
    in context: ModelContext,
    operation: String
  ) throws(DDayStoreError) {
    record.photoThumbnail = cardPhoto.thumbnail
    record.photoID = photoID
    if let photoRecord = try self.fetchPhotoRecord(dDayID: record.id, in: context, operation: operation) {
      photoRecord.photoID = photoID
      photoRecord.imageData = cardPhoto.image
    } else {
      context.insert(DDayPhotoRecord(dDayID: record.id, photoID: photoID, imageData: cardPhoto.image))
    }
  }
}
