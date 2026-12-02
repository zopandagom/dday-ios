import Core
import DDayStoreInterface
import DDayStoreTesting
import Foundation

/// 기념일 보기 쓰기(`updateTimelineFilter`)만 늘 `.saveFailed` 로 실패하는 저장소 (기념일 보기 저장 실패 시나리오).
/// 나머지는 `base` 그대로.
final class TimelineFilterFailingStore: DDayStoreClient {
  private let base: any DDayStoreClient

  init(base: any DDayStoreClient) {
    self.base = base
  }

  func fetchAll() async throws(DDayStoreError) -> [DDay] {
    try await self.base.fetchAll()
  }

  func add(_ draft: DDayDraft) async throws(DDayStoreError) -> DDay {
    try await self.base.add(draft)
  }

  func update(id: UUID, _ draft: DDayDraft) async throws(DDayStoreError) -> DDay {
    try await self.base.update(id: id, draft)
  }

  func delete(id: UUID) async throws(DDayStoreError) {
    try await self.base.delete(id: id)
  }

  func fetchPhoto(id: UUID) async throws(DDayStoreError) -> Data? {
    try await self.base.fetchPhoto(id: id)
  }

  func fetchFolders() async throws(DDayStoreError) -> [DDayFolder] {
    try await self.base.fetchFolders()
  }

  func addFolder(_ draft: DDayFolderDraft) async throws(DDayStoreError) -> DDayFolder {
    try await self.base.addFolder(draft)
  }

  func updateFolder(id: UUID, _ draft: DDayFolderDraft) async throws(DDayStoreError) -> DDayFolder {
    try await self.base.updateFolder(id: id, draft)
  }

  func moveFolders(_ orderedIDs: [UUID]) async throws(DDayStoreError) -> [DDayFolder] {
    try await self.base.moveFolders(orderedIDs)
  }

  func deleteFolder(id: UUID, dDays: FolderDeletion) async throws(DDayStoreError) -> [UUID] {
    try await self.base.deleteFolder(id: id, dDays: dDays)
  }

  func updateTimelineFilter(id _: UUID, _: DDayTimelineFilter) async throws(DDayStoreError) -> DDay {
    throw .saveFailed
  }
}

/// 기념일 보기 쓰기(`updateTimelineFilter`)만 `delay` 만큼 늦는 저장소 (느린 기념일 보기 저장 시나리오: 쓰는 동안 연달아
/// 누르면 Model 이 마지막 값으로 한 번 더 쓰는지 본다). 나머지는 `base` 그대로.
final class SlowTimelineFilterStore: DDayStoreClient {
  private let base: any DDayStoreClient
  private let delay: Duration

  init(base: any DDayStoreClient, delay: Duration) {
    self.base = base
    self.delay = delay
  }

  func fetchAll() async throws(DDayStoreError) -> [DDay] {
    try await self.base.fetchAll()
  }

  func add(_ draft: DDayDraft) async throws(DDayStoreError) -> DDay {
    try await self.base.add(draft)
  }

  func update(id: UUID, _ draft: DDayDraft) async throws(DDayStoreError) -> DDay {
    try await self.base.update(id: id, draft)
  }

  func delete(id: UUID) async throws(DDayStoreError) {
    try await self.base.delete(id: id)
  }

  func fetchPhoto(id: UUID) async throws(DDayStoreError) -> Data? {
    try await self.base.fetchPhoto(id: id)
  }

  func fetchFolders() async throws(DDayStoreError) -> [DDayFolder] {
    try await self.base.fetchFolders()
  }

  func addFolder(_ draft: DDayFolderDraft) async throws(DDayStoreError) -> DDayFolder {
    try await self.base.addFolder(draft)
  }

  func updateFolder(id: UUID, _ draft: DDayFolderDraft) async throws(DDayStoreError) -> DDayFolder {
    try await self.base.updateFolder(id: id, draft)
  }

  func moveFolders(_ orderedIDs: [UUID]) async throws(DDayStoreError) -> [DDayFolder] {
    try await self.base.moveFolders(orderedIDs)
  }

  func deleteFolder(id: UUID, dDays: FolderDeletion) async throws(DDayStoreError) -> [UUID] {
    try await self.base.deleteFolder(id: id, dDays: dDays)
  }

  /// 기다린 뒤 `base` 에 쓴다. 취소는 보지 않는다.
  func updateTimelineFilter(id: UUID, _ filter: DDayTimelineFilter) async throws(DDayStoreError) -> DDay {
    try? await Task.sleep(for: self.delay)
    return try await self.base.updateTimelineFilter(id: id, filter)
  }
}
