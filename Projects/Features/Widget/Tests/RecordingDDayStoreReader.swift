import DDayStoreInterface
import DDayStoreTesting
import Foundation
import Synchronization

/// 호출 순서를 남기는 기록용 Reader. 안쪽 `DDayStoreClientFake` 에 그대로 넘긴다 (Fake 는 Reader 호출 기록을 갖지 않는다).
/// 테스트 17·17a 가 사진 하나만 읽는지(다른 디데이의 사진·썸네일을 읽지 않는지, 잠금 화면에서 사진을 읽지 않는지) 센다.
final class RecordingDDayStoreReader: DDayStoreReader {
  enum Call: Equatable {
    case fetchAllWithoutPhotos
    case fetchFolders
    case fetchPhoto(UUID)
    case fetchThumbnail(UUID)
    case isMigrationFailed
  }

  let fake: DDayStoreClientFake
  private let recorded = Mutex<[Call]>([])

  init(_ fake: DDayStoreClientFake) {
    self.fake = fake
  }

  /// 지금까지의 호출 (순서대로).
  var calls: [Call] {
    self.recorded.withLock { $0 }
  }

  func fetchAllWithoutPhotos() async throws(DDayStoreError) -> [DDay] {
    self.record(.fetchAllWithoutPhotos)
    return try await self.fake.fetchAllWithoutPhotos()
  }

  func fetchFolders() async throws(DDayStoreError) -> [DDayFolder] {
    self.record(.fetchFolders)
    return try await self.fake.fetchFolders()
  }

  func fetchPhoto(id: UUID) async throws(DDayStoreError) -> Data? {
    self.record(.fetchPhoto(id))
    return try await self.fake.fetchPhoto(id: id)
  }

  func fetchThumbnail(id: UUID) async throws(DDayStoreError) -> Data? {
    self.record(.fetchThumbnail(id))
    return try await self.fake.fetchThumbnail(id: id)
  }

  func isMigrationFailed() async -> Bool {
    self.record(.isMigrationFailed)
    return await self.fake.isMigrationFailed()
  }

  private func record(_ call: Call) {
    self.recorded.withLock { $0.append(call) }
  }
}
