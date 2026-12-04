import Core
import DDayStoreInterface
import Foundation
import Synchronization
@testable import DDayStoreImpl

/// 임시 폴더에 옛 위치(legacy)와 그룹 위치를 두는 저장소 위치. 테스트가 끝나면 `remove()` 로 지운다.
/// 그룹 `Library/Application Support` 는 만들지 않는다 (`resolve` 가 만든다).
struct TemporaryStoreLocation {
  let root: URL
  let location: DDayStoreLocation

  init(hasGroup: Bool = true) throws {
    self.root = URL.temporaryDirectory.appending(path: "DDayStoreLocation-\(UUID().uuidString)")
    let legacyDirectory = self.root.appending(path: "app/Library/Application Support", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: legacyDirectory, withIntermediateDirectories: true)
    let groupSupport = self.root.appending(path: "group/Library/Application Support", directoryHint: .isDirectory)
    self.location = DDayStoreLocation(
      legacyDirectory: legacyDirectory,
      groupSupportDirectory: hasGroup ? groupSupport : nil
    )
  }

  var groupSupport: URL { self.location.groupSupportDirectory! }
  var groupDirectory: URL { self.location.groupStoreDirectory! }
  var groupStoreURL: URL { self.location.groupStoreURL! }
  var cleanupMarker: URL { self.location.cleanupPendingMarkerURL! }
  var failureMarker: URL { self.location.migrationFailedMarkerURL! }

  func legacyItem(_ name: String) -> URL {
    self.location.legacyDirectory.appending(path: name)
  }

  func groupItem(_ name: String) -> URL {
    self.groupDirectory.appending(path: name)
  }

  /// 옛 위치에 남은 항목 이름 (네 이름 중, 순서대로).
  var legacyItemNames: [String] {
    DDayStoreLocation.storeItemNames.filter { self.legacyItem($0).fileExists }
  }

  /// 그룹 `Library/Application Support` 안의 준비 폴더 이름.
  var stagingNames: [String] {
    let names = (try? FileManager.default.contentsOfDirectory(atPath: self.groupSupport.path(percentEncoded: false)))
      ?? []
    return names.filter { $0.hasPrefix(DDayStoreLocation.stagingPrefix) }
  }

  /// 옛 위치에 가짜 항목을 만든다 (파일은 3바이트, `.DDay_SUPPORT` 는 파일 하나가 든 폴더). SwiftData 로 열지 않는 테스트용.
  func makeDummyLegacyItems(_ names: [String]) throws {
    try Self.makeDummyItems(names, in: self.location.legacyDirectory)
  }

  static func makeDummyItems(_ names: [String], in directory: URL) throws {
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    for name in names {
      let url = directory.appending(path: name)
      if name == ".DDay_SUPPORT" {
        let external = url.appending(path: "_EXTERNAL_DATA")
        try FileManager.default.createDirectory(at: external, withIntermediateDirectories: true)
        try Data([7]).write(to: external.appending(path: "DUMMY"))
      } else {
        try Data([1, 2, 3]).write(to: url)
      }
    }
  }

  /// 그 경로를 여는 새 Impl (기본 폴더 준비 포함, 이전 없음).
  static func store(at url: URL, now: @escaping @Sendable () -> Date = Date.init) -> DDayStoreClientImpl {
    DDayStoreClientImpl(openContainer: { try DDayStoreClientImpl.makeContainer(url: url) }, now: now)
  }

  func remove() {
    try? FileManager.default.removeItem(at: self.root)
  }
}

/// 저장소의 읽을 수 있는 값 전체 (이전 전후 비교용).
struct StoreSnapshot: Equatable {
  var dDays: [DDay]
  var folders: [DDayFolder]
  var photos: [UUID: Data?]

  static func read(_ store: DDayStoreClientImpl) async throws -> StoreSnapshot {
    let dDays = try await store.fetchAll()
    var photos: [UUID: Data?] = [:]
    for dDay in dDays {
      photos[dDay.id] = try await store.fetchPhoto(id: dDay.id)
    }
    return try await StoreSnapshot(dDays: dDays, folders: store.fetchFolders(), photos: photos)
  }
}

/// 실제 SwiftData 저장소 채우기.
enum LegacySeed {
  /// 1MB 넘는 압축본 (외부 저장 파일이 되는 크기).
  static let largeImage = Data(repeating: 0xAB, count: 1_200_000)

  /// Impl API 로 폴더 1개 추가·디데이 3개(큰 압축본 사진 하나, 작은 사진 하나, 사진 없음 하나)·기념일 보기 바꿈.
  /// 기본 폴더도 처음 열 때 생긴다 (메타 있음). Impl 은 이 함수 안에서만 쓰고 놓는다.
  @discardableResult
  static func fill(at url: URL) async throws -> StoreSnapshot {
    let store = TemporaryStoreLocation.store(at: url, now: TestClock().next)
    let folder = try await store.addFolder(DDayFolderDraft(name: .custom("여행"), color: .mint, icon: .airplane))
    let big = try await store.add(Sample.draft(
      "큰 사진",
      photo: .replace(CardPhoto(image: Self.largeImage, thumbnail: Data([0xB0, 1])))
    ))
    _ = try await store.add(Sample.draft("작은 사진", photo: .replace(Sample.cardPhoto(seed: 2))))
    var plain = Sample.draft("사진 없음")
    plain.folderID = folder.id
    _ = try await store.add(plain)
    _ = try await store.updateTimelineFilter(
      id: big.id,
      DDayTimelineFilter(showsHundredDays: false, showsAnniversaries: true)
    )
    return try await StoreSnapshot.read(store)
  }

  /// 저장소 옆 `_EXTERNAL_DATA` 의 파일 수.
  static func externalFileCount(besideStore url: URL) -> Int {
    let directory = url.deletingLastPathComponent().appending(path: ".DDay_SUPPORT/_EXTERNAL_DATA")
    return (try? FileManager.default.contentsOfDirectory(atPath: directory.path(percentEncoded: false)).count) ?? 0
  }
}

extension DDayStoreMigration.Steps {
  /// 검증만 건너뛰는 Steps (가짜 파일로 파일 규칙만 보는 테스트).
  static let skippingVerify: Self = {
    var steps = Self.live
    steps.verify = { _, _ in }
    return steps
  }()
}

struct StepError: Error {}

/// 부른 횟수를 센다 (`@Sendable` 클로저에서 부른다).
final class CallCounter: Sendable {
  private let count = Mutex(0)

  var value: Int {
    self.count.withLock { $0 }
  }

  func increment() {
    self.count.withLock { $0 += 1 }
  }
}
