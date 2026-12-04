import Core
import DDayStoreInterface
import Foundation
import Testing
@testable import DDayStoreImpl

/// 옛 저장소를 App Group 으로 옮기는 `resolve` 의 상태별 동작과 불변식 D.
struct DDayStoreMigrationTests {
  @Test("그룹이 없으면 옛 URL 을 열고 아무것도 옮기거나 지우지 않는다")
  func groupUnavailable() throws {
    let temp = try TemporaryStoreLocation(hasGroup: false)
    defer { temp.remove() }
    try temp.makeDummyLegacyItems(DDayStoreLocation.storeItemNames)

    let (url, outcome) = DDayStoreMigration.resolve(temp.location, steps: .skippingVerify)

    #expect(outcome == .legacyGroupUnavailable)
    #expect(url == temp.location.legacyStoreURL)
    #expect(temp.legacyItemNames == DDayStoreLocation.storeItemNames)
  }

  @Test("새 설치는 그룹 URL 이고 DDayStore 폴더를 만들며 준비 폴더·이전 표시가 없다")
  func newInstall() throws {
    let temp = try TemporaryStoreLocation()
    defer { temp.remove() }

    let (url, outcome) = DDayStoreMigration.resolve(temp.location)

    #expect(outcome == .group(migrated: false))
    #expect(url == temp.groupStoreURL)
    #expect(temp.groupDirectory.fileExists)
    #expect(temp.stagingNames.isEmpty)
    #expect(!temp.cleanupMarker.fileExists)
  }

  @Test("새 설치 + 옛 파편(-wal 만)은 지우지 않는다")
  func newInstallKeepsLegacyFragment() throws {
    let temp = try TemporaryStoreLocation()
    defer { temp.remove() }
    try temp.makeDummyLegacyItems(["DDay.store-wal"])

    let (url, outcome) = DDayStoreMigration.resolve(temp.location)

    #expect(outcome == .group(migrated: false))
    #expect(url == temp.groupStoreURL)
    #expect(temp.legacyItemNames == ["DDay.store-wal"])
  }

  @Test("새 설치 + 저장소 없는 DDayStore 폴더는 비우고 다시 만든다", arguments: [[], ["DDay.store-wal"]])
  func newInstallClearsStorelessGroupDirectory(fragments: [String]) throws {
    let temp = try TemporaryStoreLocation()
    defer { temp.remove() }
    try TemporaryStoreLocation.makeDummyItems(fragments, in: temp.groupDirectory)

    let (url, outcome) = DDayStoreMigration.resolve(temp.location)

    #expect(outcome == .group(migrated: false))
    #expect(url == temp.groupStoreURL)
    #expect(temp.groupDirectory.fileExists)
    #expect(try FileManager.default.contentsOfDirectory(atPath: temp.groupDirectory.path(percentEncoded: false))
      .isEmpty)
  }

  @Test("이전 성공: 그룹에서 이전 전 값이 그대로이고 옛 항목·준비 폴더·이전 표시·실패 표시가 없다")
  func migrationSucceeds() async throws {
    let temp = try TemporaryStoreLocation()
    defer { temp.remove() }
    let before = try await LegacySeed.fill(at: temp.location.legacyStoreURL)
    // iOS 에서도 큰 압축본이 외부 저장 파일이 되는지 먼저 고정한다 (검증이 이 파일 이름을 비교한다).
    #expect(LegacySeed.externalFileCount(besideStore: temp.location.legacyStoreURL) >= 1)
    #expect(before.folders.count == 6)

    let (url, outcome) = DDayStoreMigration.resolve(temp.location)

    #expect(outcome == .group(migrated: true))
    #expect(url == temp.groupStoreURL)
    let after = try await StoreSnapshot.read(TemporaryStoreLocation.store(at: temp.groupStoreURL))
    #expect(after == before)
    // 메타가 함께 옮겨져 기본 폴더가 다시 생기지 않는다.
    #expect(after.folders.count == 6)
    #expect(temp.legacyItemNames.isEmpty)
    #expect(temp.stagingNames.isEmpty)
    #expect(!temp.cleanupMarker.fileExists)
    #expect(!temp.failureMarker.fileExists)
  }

  @Test("이미 이전됨 + 이전 표시 + 옛 항목 남음: 옛 항목과 이전 표시를 지우고 그룹은 그대로")
  func resumesLegacyCleanup() throws {
    let temp = try TemporaryStoreLocation()
    defer { temp.remove() }
    try TemporaryStoreLocation.makeDummyItems(["DDay.store"], in: temp.groupDirectory)
    try Data().write(to: temp.cleanupMarker)
    try temp.makeDummyLegacyItems(["DDay.store-shm", ".DDay_SUPPORT"])

    let (url, outcome) = DDayStoreMigration.resolve(temp.location)

    #expect(outcome == .group(migrated: false))
    #expect(url == temp.groupStoreURL)
    #expect(try Data(contentsOf: temp.groupStoreURL) == Data([1, 2, 3]))
    #expect(temp.legacyItemNames.isEmpty)
    #expect(!temp.cleanupMarker.fileExists)
  }

  @Test("그룹 저장소 있음 + 이전 표시 없음: 다른 내용의 옛 저장소를 지우지 않는다")
  func keepsLegacyWithoutCleanupMarker() async throws {
    let temp = try TemporaryStoreLocation()
    defer { temp.remove() }
    try FileManager.default.createDirectory(at: temp.groupDirectory, withIntermediateDirectories: true)
    let group = try await StoreSnapshot.read(TemporaryStoreLocation.store(at: temp.groupStoreURL))
    let legacy = try await LegacySeed.fill(at: temp.location.legacyStoreURL)
    let legacyNames = temp.legacyItemNames

    let (url, outcome) = DDayStoreMigration.resolve(temp.location)

    #expect(outcome == .group(migrated: false))
    #expect(url == temp.groupStoreURL)
    #expect(temp.legacyItemNames == legacyNames)
    #expect(try await StoreSnapshot.read(TemporaryStoreLocation.store(at: temp.location.legacyStoreURL)) == legacy)
    #expect(try await StoreSnapshot.read(TemporaryStoreLocation.store(at: temp.groupStoreURL)) == group)
  }

  @Test(
    "저장소 없는 DDayStore 폴더 + 옛 저장소: 이전에 성공하고 그 뒤에만 옛 항목을 지운다",
    arguments: [[], ["DDay.store-wal", ".DDay_SUPPORT"]]
  )
  func migratesOverStorelessGroupDirectory(fragments: [String]) async throws {
    let temp = try TemporaryStoreLocation()
    defer { temp.remove() }
    try FileManager.default.createDirectory(at: temp.groupDirectory, withIntermediateDirectories: true)
    try TemporaryStoreLocation.makeDummyItems(fragments, in: temp.groupDirectory)
    let before = try await LegacySeed.fill(at: temp.location.legacyStoreURL)

    let (url, outcome) = DDayStoreMigration.resolve(temp.location)

    #expect(outcome == .group(migrated: true))
    #expect(url == temp.groupStoreURL)
    #expect(try await StoreSnapshot.read(TemporaryStoreLocation.store(at: temp.groupStoreURL)) == before)
    #expect(temp.legacyItemNames.isEmpty)
  }
}
