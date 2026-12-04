import Core
import DDayStoreInterface
import Foundation
import Testing
@testable import DDayStoreImpl

/// 커밋(이름 바꾸기) 뒤에는 옛 위치로 돌아가지 않는다 (D5): `moveItem` 이 던졌지만 옮겨짐, 확인 실패, 저장소 파일 안 보임.
struct DDayStoreMigrationCommitTests {
  @Test("moveItem 이 옮긴 뒤 던지면 커밋된 것으로 보고 그룹을 연다 (옛 항목 정리)")
  func movedButThrew() async throws {
    let temp = try TemporaryStoreLocation()
    defer { temp.remove() }
    let before = try await LegacySeed.fill(at: temp.location.legacyStoreURL)
    var steps = DDayStoreMigration.Steps.live
    steps.moveItem = { from, destination in
      try FileManager.default.moveItem(at: from, to: destination)
      throw StepError()
    }

    let (url, outcome) = DDayStoreMigration.resolve(temp.location, steps: steps)

    #expect(outcome == .group(migrated: true))
    #expect(url == temp.groupStoreURL)
    #expect(temp.legacyItemNames.isEmpty)
    #expect(!temp.cleanupMarker.fileExists)
    #expect(!temp.failureMarker.fileExists)
    #expect(temp.stagingNames.isEmpty)
    #expect(try await StoreSnapshot.read(TemporaryStoreLocation.store(at: temp.groupStoreURL)) == before)
  }

  @Test("이름 바꾸기 뒤 이전 표시가 안 보이면 그룹을 열고 옛 항목은 남긴다. 그 뒤 쓰기도 잃지 않는다")
  func committedButMarkerNotVisible() async throws {
    let temp = try TemporaryStoreLocation()
    defer { temp.remove() }
    let before = try await LegacySeed.fill(at: temp.location.legacyStoreURL)
    let legacyNames = temp.legacyItemNames
    var steps = DDayStoreMigration.Steps.live
    steps.moveItem = { from, destination in
      try FileManager.default.moveItem(at: from, to: destination)
      try FileManager.default.removeItem(at: destination.appending(path: DDayStoreLocation.cleanupPendingMarkerName))
    }

    let (url, outcome) = DDayStoreMigration.resolve(temp.location, steps: steps)

    #expect(outcome == .group(migrated: true))
    #expect(url == temp.groupStoreURL)
    #expect(temp.legacyItemNames == legacyNames)
    #expect(!temp.failureMarker.fileExists)
    #expect(try await StoreSnapshot.read(TemporaryStoreLocation.store(at: temp.groupStoreURL)) == before)

    let app = DDayStoreClientImpl(location: temp.location)
    let added = try await app.add(Sample.draft("이전 뒤 추가"))
    let next = DDayStoreMigration.resolve(temp.location)

    #expect(next.outcome == .group(migrated: false))
    let group = try await StoreSnapshot.read(TemporaryStoreLocation.store(at: temp.groupStoreURL))
    #expect(group.dDays.contains(added))
    #expect(group.dDays.count == before.dDays.count + 1)
    #expect(temp.legacyItemNames.contains(DDayStoreLocation.storeFileName))
    #expect(try await StoreSnapshot.read(TemporaryStoreLocation.store(at: temp.location.legacyStoreURL)) == before)
  }

  @Test("이름 바꾸기가 돌아왔는데 저장소 파일이 안 보이면 아무것도 열지 않고, 다음 resolve 가 다시 옮긴다")
  func commitNotVisibleOpensNothing() throws {
    let temp = try TemporaryStoreLocation()
    defer { temp.remove() }
    try temp.makeDummyLegacyItems(DDayStoreLocation.storeItemNames)
    var steps = DDayStoreMigration.Steps.skippingVerify
    steps.moveItem = { _, _ in }

    let (url, outcome) = DDayStoreMigration.resolve(temp.location, steps: steps)

    #expect(outcome == .commitNotVisible)
    #expect(url == nil)
    #expect(!temp.groupStoreURL.fileExists)
    #expect(temp.legacyItemNames == DDayStoreLocation.storeItemNames)
    #expect(temp.stagingNames.isEmpty)
    #expect(temp.failureMarker.fileExists)

    let retry = DDayStoreMigration.resolve(temp.location, steps: .skippingVerify)

    #expect(retry.outcome == .group(migrated: true))
    #expect(retry.url == temp.groupStoreURL)
    #expect(temp.legacyItemNames.isEmpty)
    #expect(!temp.failureMarker.fileExists)
  }

  @Test("커밋 뒤 저장소 파일이 안 보이면 그 호출은 loadFailed·1회 알림이고, 다음 호출이 다시 옮겨 연다")
  func commitNotVisibleRetriesInSameRun() async throws {
    let temp = try TemporaryStoreLocation()
    defer { temp.remove() }
    let before = try await LegacySeed.fill(at: temp.location.legacyStoreURL)
    let moves = CallCounter()
    var steps = DDayStoreMigration.Steps.live
    steps.moveItem = { from, destination in
      moves.increment()
      if moves.value > 1 {
        try FileManager.default.moveItem(at: from, to: destination)
      }
    }
    let changes = CallCounter()
    let store = DDayStoreClientImpl(location: temp.location, steps: steps, didChange: { changes.increment() })

    await #expect(throws: DDayStoreError.loadFailed) {
      try await store.fetchAll()
    }

    #expect(!temp.groupStoreURL.fileExists)
    #expect(await store.isMigrationFailed())
    #expect(changes.value == 1)

    #expect(try await StoreSnapshot.read(store) == before)

    #expect(temp.legacyItemNames.isEmpty)
    #expect(await store.isMigrationFailed() == false)
    #expect(changes.value == 2)
  }

  @Test("커밋 자리에 저장소 파일이 생기면(targetOccupied) 옛 위치로 가지 않고 그룹을 연다. 옛 항목은 남긴다")
  func targetOccupiedOpensGroup() throws {
    let temp = try TemporaryStoreLocation()
    defer { temp.remove() }
    try temp.makeDummyLegacyItems(DDayStoreLocation.storeItemNames)
    let groupDirectory = temp.groupDirectory
    var steps = DDayStoreMigration.Steps.skippingVerify
    steps.verify = { _, _ in
      try TemporaryStoreLocation.makeDummyItems([DDayStoreLocation.storeFileName], in: groupDirectory)
    }

    let (url, outcome) = DDayStoreMigration.resolve(temp.location, steps: steps)

    #expect(outcome == .group(migrated: true))
    #expect(url == temp.groupStoreURL)
    #expect(temp.legacyItemNames == DDayStoreLocation.storeItemNames)
    #expect(!temp.cleanupMarker.fileExists)
    #expect(!temp.failureMarker.fileExists)
    #expect(temp.stagingNames.isEmpty)
  }
}
