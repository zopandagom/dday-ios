import Core
import DDayStoreInterface
import DDayStoreTesting
import Foundation
import Synchronization

/// `fetchPhoto` 와 (`holdsTimelineFilterWrites` 일 때) `updateTimelineFilter` 를 멈추는 저장소. 멈추는 호출은 인자를
/// 기록하고, 테스트가 `resumeFetchPhoto`·`resumeTimelineFilter…` 할 때까지 멈춘다.
/// 멈춘 호출은 시작한 순서대로 쌓이고, `resumeFetchPhoto(at:)` 로 끝낼 차례를 고를 수 있다 (늦게 온 옛 결과 테스트용).
/// 그 밖의 메서드는 안에 둔 `DDayStoreClientFake` 에 넘긴다. 각 테스트는 시작한 호출을 모두 resume 한다.
/// continuation 은 잠금 안에서 꺼내기만 하고 resume 은 잠금 밖에서 한다.
final class ControlledPhotoStore: DDayStoreClient {
  private struct State {
    var fetchPhotoCallIDs: [UUID] = []
    var pendingFetchPhotos: [CheckedContinuation<Result<Data?, DDayStoreError>, Never>] = []
    var timelineFilterCalls: [TimelineFilterCall] = []
    var pendingTimelineFilters: [PendingTimelineFilter] = []
  }

  /// `updateTimelineFilter` 에 넘긴 인자.
  struct TimelineFilterCall: Equatable {
    let id: UUID
    let filter: DDayTimelineFilter
  }

  private struct PendingTimelineFilter {
    let call: TimelineFilterCall
    let continuation: CheckedContinuation<Result<DDay, DDayStoreError>, Never>
  }

  private let state = Mutex(State())
  private let base: DDayStoreClientFake
  private let holdsTimelineFilterWrites: Bool

  /// `holdsTimelineFilterWrites` 면 `updateTimelineFilter` 가 멈추고, 아니면 기록만 하고 `base` 에 넘긴다.
  init(base: DDayStoreClientFake = DDayStoreClientFake(), holdsTimelineFilterWrites: Bool = false) {
    self.base = base
    self.holdsTimelineFilterWrites = holdsTimelineFilterWrites
  }

  /// `updateTimelineFilter` 를 부른 인자 (부른 순서).
  var timelineFilterCalls: [TimelineFilterCall] {
    self.state.withLock { $0.timelineFilterCalls }
  }

  /// 아직 끝나지 않은 `updateTimelineFilter` 수.
  var pendingTimelineFilterCount: Int {
    self.state.withLock { $0.pendingTimelineFilters.count }
  }

  /// `fetchPhoto` 를 부른 id (부른 순서).
  var fetchPhotoCallIDs: [UUID] {
    self.state.withLock { $0.fetchPhotoCallIDs }
  }

  /// 아직 끝나지 않은 `fetchPhoto` 수.
  var pendingFetchPhotoCount: Int {
    self.state.withLock { $0.pendingFetchPhotos.count }
  }

  // MARK: - DDayStoreClient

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
    let result = await withCheckedContinuation { continuation in
      self.state.withLock { state in
        state.fetchPhotoCallIDs.append(id)
        state.pendingFetchPhotos.append(continuation)
      }
    }
    switch result {
    case let .success(data): return data
    case let .failure(error): throw error
    }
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

  func updateTimelineFilter(id: UUID, _ filter: DDayTimelineFilter) async throws(DDayStoreError) -> DDay {
    let call = TimelineFilterCall(id: id, filter: filter)
    guard self.holdsTimelineFilterWrites else {
      self.state.withLock { $0.timelineFilterCalls.append(call) }
      return try await self.base.updateTimelineFilter(id: id, filter)
    }
    let result = await withCheckedContinuation { continuation in
      self.state.withLock { state in
        state.timelineFilterCalls.append(call)
        state.pendingTimelineFilters.append(PendingTimelineFilter(call: call, continuation: continuation))
      }
    }
    return try result.get()
  }

  // MARK: - 테스트 조작

  /// 멈춘 `fetchPhoto` 중 `index` 번째(시작 순서, 0 이 가장 먼저)를 `result` 로 끝낸다.
  func resumeFetchPhoto(at index: Int = 0, with result: Result<Data?, DDayStoreError>) throws {
    let continuation = self.state.withLock { state in
      state.pendingFetchPhotos.indices.contains(index) ? state.pendingFetchPhotos.remove(at: index) : nil
    }
    guard let continuation else { throw ControlledStoreError.nothingPending }
    continuation.resume(returning: result)
  }

  /// 가장 먼저 멈춘 `updateTimelineFilter` 를 `result` 로 끝낸다.
  func resumeTimelineFilter(with result: Result<DDay, DDayStoreError>) throws {
    try self.takeFirstPendingTimelineFilter().continuation.resume(returning: result)
  }

  /// 가장 먼저 멈춘 `updateTimelineFilter` 를 `base` 에 넘겨 그 결과로 끝내고, 그 결과를 돌려준다 (성공 경로).
  @discardableResult
  func resumeTimelineFilterFromBase() async throws -> Result<DDay, DDayStoreError> {
    let pending = try self.takeFirstPendingTimelineFilter()
    let result: Result<DDay, DDayStoreError>
    do {
      result = try await .success(self.base.updateTimelineFilter(id: pending.call.id, pending.call.filter))
    } catch {
      result = .failure(error)
    }
    pending.continuation.resume(returning: result)
    return result
  }

  /// 멈춘 `updateTimelineFilter` 가 `count` 개 이상이 될 때까지 기다린다.
  func waitForPendingTimelineFilters(_ count: Int = 1) async throws {
    for attempt in 0 ..< 1000 {
      if self.state.withLock({ $0.pendingTimelineFilters.count >= count }) {
        return
      }
      if attempt < 100 {
        await Task.yield()
      } else {
        try await Task.sleep(for: .milliseconds(1))
      }
    }
    throw ControlledStoreError.timedOut("updateTimelineFilter \(count)개")
  }

  private func takeFirstPendingTimelineFilter() throws -> PendingTimelineFilter {
    let pending = self.state.withLock { state in
      state.pendingTimelineFilters.isEmpty ? nil : state.pendingTimelineFilters.removeFirst()
    }
    guard let pending else { throw ControlledStoreError.nothingPending }
    return pending
  }

  /// 멈춘 `fetchPhoto` 가 `count` 개 이상이 될 때까지 기다린다.
  func waitForPendingFetchPhotos(_ count: Int = 1) async throws {
    for attempt in 0 ..< 1000 {
      if self.state.withLock({ $0.pendingFetchPhotos.count >= count }) {
        return
      }
      if attempt < 100 {
        await Task.yield()
      } else {
        try await Task.sleep(for: .milliseconds(1))
      }
    }
    throw ControlledStoreError.timedOut("fetchPhoto \(count)개")
  }
}
