import Core
import DDayStoreInterface
import Foundation
import Testing
@testable import DDayStoreImpl

/// `resolve` 의 실패·정리 경로 (커밋 전 실패·복사·검증 실패, 옛 항목 정리, 실패 표시, 준비 폴더).
/// 커밋 뒤 확인 실패는 `DDayStoreMigrationCommitTests`.
struct DDayStoreMigrationFailureTests {
  @Test("커밋 실패: 옛 저장소 그대로, 준비 폴더 없음, 실패 표시 있음")
  func commitFailure() async throws {
    let temp = try TemporaryStoreLocation()
    defer { temp.remove() }
    let before = try await LegacySeed.fill(at: temp.location.legacyStoreURL)
    let legacyNames = temp.legacyItemNames
    var steps = DDayStoreMigration.Steps.live
    steps.moveItem = { _, _ in throw StepError() }

    let (url, outcome) = DDayStoreMigration.resolve(temp.location, steps: steps)

    #expect(outcome == .legacyMigrationFailed)
    #expect(url == temp.location.legacyStoreURL)
    #expect(temp.legacyItemNames == legacyNames)
    #expect(try await StoreSnapshot.read(TemporaryStoreLocation.store(at: temp.location.legacyStoreURL)) == before)
    #expect(temp.stagingNames.isEmpty)
    #expect(temp.failureMarker.fileExists)
  }

  @Test("옛 항목 삭제가 일부 실패하면 이전 표시가 남고, 다음 resolve 가 남은 항목과 이전 표시를 지운다")
  func partialLegacyCleanup() throws {
    let temp = try TemporaryStoreLocation()
    defer { temp.remove() }
    try temp.makeDummyLegacyItems(DDayStoreLocation.storeItemNames)
    var steps = DDayStoreMigration.Steps.skippingVerify
    steps.removeLegacyItem = { url in
      if url.lastPathComponent == "DDay.store-shm" {
        throw StepError()
      }
      try FileManager.default.removeItem(at: url)
    }

    let first = DDayStoreMigration.resolve(temp.location, steps: steps)

    #expect(first.outcome == .group(migrated: true))
    #expect(temp.legacyItemNames == ["DDay.store-shm"])
    #expect(temp.cleanupMarker.fileExists)

    let second = DDayStoreMigration.resolve(temp.location, steps: .skippingVerify)

    #expect(second.outcome == .group(migrated: false))
    #expect(temp.legacyItemNames.isEmpty)
    #expect(!temp.cleanupMarker.fileExists)
  }

  @Test("removeLegacyItems 는 그룹 저장소 파일이나 이전 표시가 없으면 아무것도 지우지 않는다", arguments: [true, false])
  func removeLegacyItemsRequiresVerifiedTarget(hasStore: Bool) throws {
    let temp = try TemporaryStoreLocation()
    defer { temp.remove() }
    try temp.makeDummyLegacyItems(DDayStoreLocation.storeItemNames)
    try FileManager.default.createDirectory(at: temp.groupDirectory, withIntermediateDirectories: true)
    if hasStore {
      try TemporaryStoreLocation.makeDummyItems(["DDay.store"], in: temp.groupDirectory)
    } else {
      try Data().write(to: temp.cleanupMarker)
    }
    let removed = CallCounter()
    var steps = DDayStoreMigration.Steps.live
    steps.removeLegacyItem = { url in
      removed.increment()
      try FileManager.default.removeItem(at: url)
    }

    DDayStoreMigration.removeLegacyItems(temp.location, steps: steps)

    #expect(removed.value == 0)
    #expect(temp.legacyItemNames == DDayStoreLocation.storeItemNames)
  }

  @Test("실패 표시: 실패한 resolve 뒤 있고, 다음 성공 resolve 뒤 없다")
  func failureMarkerClearedBySuccess() throws {
    let temp = try TemporaryStoreLocation()
    defer { temp.remove() }
    try temp.makeDummyLegacyItems(["DDay.store"])
    var failing = DDayStoreMigration.Steps.skippingVerify
    failing.copyItem = { _, _ in throw StepError() }

    _ = DDayStoreMigration.resolve(temp.location, steps: failing)
    #expect(temp.failureMarker.fileExists)

    let (_, outcome) = DDayStoreMigration.resolve(temp.location, steps: .skippingVerify)
    #expect(outcome == .group(migrated: true))
    #expect(!temp.failureMarker.fileExists)
  }

  @Test("실패 표시: 새 설치 행과 이미 이전됨 행도 지운다", arguments: [true, false])
  func failureMarkerClearedByOtherRows(alreadyMigrated: Bool) throws {
    let temp = try TemporaryStoreLocation()
    defer { temp.remove() }
    try FileManager.default.createDirectory(at: temp.groupSupport, withIntermediateDirectories: true)
    try Data().write(to: temp.failureMarker)
    if alreadyMigrated {
      try TemporaryStoreLocation.makeDummyItems(["DDay.store"], in: temp.groupDirectory)
    }

    let (_, outcome) = DDayStoreMigration.resolve(temp.location)

    #expect(outcome == .group(migrated: false))
    #expect(!temp.failureMarker.fileExists)
  }

  @Test("남은 준비 폴더를 지운다 (이전과 새 설치 모두)", arguments: [true, false])
  func removesLeftoverStaging(hasLegacy: Bool) throws {
    let temp = try TemporaryStoreLocation()
    defer { temp.remove() }
    try TemporaryStoreLocation.makeDummyItems(
      ["DDay.store"],
      in: temp.groupSupport.appending(path: "DDayStore.staging-x")
    )
    if hasLegacy {
      try temp.makeDummyLegacyItems(["DDay.store"])
    }

    let (_, outcome) = DDayStoreMigration.resolve(temp.location, steps: .skippingVerify)

    #expect(outcome == .group(migrated: hasLegacy))
    #expect(temp.stagingNames.isEmpty)
  }

  @Test("복사 실패: 옛 저장소 그대로, 그룹 폴더·준비 폴더 없음, 실패 표시 있음, 다음 resolve 는 성공")
  func copyFailure() async throws {
    let temp = try TemporaryStoreLocation()
    defer { temp.remove() }
    let before = try await LegacySeed.fill(at: temp.location.legacyStoreURL)
    let legacyNames = temp.legacyItemNames
    var steps = DDayStoreMigration.Steps.live
    steps.copyItem = { _, _ in throw StepError() }

    let (url, outcome) = DDayStoreMigration.resolve(temp.location, steps: steps)

    #expect(outcome == .legacyMigrationFailed)
    #expect(url == temp.location.legacyStoreURL)
    #expect(temp.legacyItemNames == legacyNames)
    #expect(!temp.groupDirectory.fileExists)
    #expect(temp.stagingNames.isEmpty)
    #expect(temp.failureMarker.fileExists)

    let retry = DDayStoreMigration.resolve(temp.location)

    #expect(retry.outcome == .group(migrated: true))
    #expect(try await StoreSnapshot.read(TemporaryStoreLocation.store(at: temp.groupStoreURL)) == before)
    #expect(!temp.failureMarker.fileExists)
  }

  @Test("검증 실패: 외부 저장 파일을 빼고 복사하면 기본 검증이 잡아 실패한다")
  func verificationFailure() async throws {
    let temp = try TemporaryStoreLocation()
    defer { temp.remove() }
    try await LegacySeed.fill(at: temp.location.legacyStoreURL)
    let legacyNames = temp.legacyItemNames
    var steps = DDayStoreMigration.Steps.live
    steps.copyItem = { from, destination in
      if from.lastPathComponent != ".DDay_SUPPORT" {
        try FileManager.default.copyItem(at: from, to: destination)
      }
    }

    let (url, outcome) = DDayStoreMigration.resolve(temp.location, steps: steps)

    #expect(outcome == .legacyMigrationFailed)
    #expect(url == temp.location.legacyStoreURL)
    #expect(temp.legacyItemNames == legacyNames)
    #expect(!temp.groupStoreURL.fileExists)
    #expect(temp.stagingNames.isEmpty)
  }
}
