import Foundation

/// 저장소 파일 위치: 앱 컨테이너의 옛 위치(legacy)와 앱·위젯이 함께 쓰는 App Group 의 새 위치.
///
/// - 옛 저장소: `<앱 Application Support>/DDay.store` (+ `-wal`·`-shm`·`.DDay_SUPPORT/`).
/// - 그룹 저장소: `<group>/Library/Application Support/DDayStore/DDay.store` (같은 네 항목이 `DDayStore/` 안).
///   `DDayStore/` 폴더가 있어도 `DDay.store` 파일이 없으면 저장소가 아니다 (읽을 수 있는 데이터가 없다).
/// - 이전 표시 `DDayStore/.legacy-cleanup-pending`: 검증을 통과한 준비 폴더 안에 커밋 전에 쓴다. 이 파일이 있는 그룹
///   저장소는 "옛 저장소를 검증해 옮긴 것이고 옛 정리가 남았다" 는 뜻이다 (`DDayStoreMigration`).
/// - 실패 표시 `<group>/Library/Application Support/DDayStore.migration-failed`: 이전이 실패한 실행이 남기고 그룹
///   저장소를 여는 실행이 지운다. 위젯이 문구를 고르는 데만 읽는다 (`isMigrationFailed()`).
/// - 테스트는 임시 폴더 두 개로 만든다. `live` 는 테스트하지 않는다 (Info.plist·실제 컨테이너).
struct DDayStoreLocation: Sendable {
  /// App Group ID 를 읽는 Info.plist 키. Tuist `Env.appGroupInfoPlistKey` 와 복제다 (둘을 함께 고친다).
  static let infoPlistKey = "DDayAppGroupIdentifier"
  static let storeFileName = "DDay.store"
  static let groupStoreDirectoryName = "DDayStore"
  static let stagingPrefix = "DDayStore.staging-"
  static let cleanupPendingMarkerName = ".legacy-cleanup-pending"
  static let migrationFailedMarkerName = "DDayStore.migration-failed"
  /// 저장소 한 벌을 이루는 항목. 지우는 순서도 이 순서다 (`DDay.store` 먼저).
  static let storeItemNames = ["DDay.store", "DDay.store-wal", "DDay.store-shm", ".DDay_SUPPORT"]

  /// 앱 컨테이너의 Application Support.
  let legacyDirectory: URL
  /// `<group>/Library/Application Support`. 그룹이 없으면 (entitlement 없는 빌드 등) nil.
  let groupSupportDirectory: URL?

  var legacyStoreURL: URL {
    self.legacyDirectory.appending(path: Self.storeFileName)
  }

  var groupStoreDirectory: URL? {
    self.groupSupportDirectory?.appending(path: Self.groupStoreDirectoryName, directoryHint: .isDirectory)
  }

  var groupStoreURL: URL? {
    self.groupStoreDirectory?.appending(path: Self.storeFileName)
  }

  var cleanupPendingMarkerURL: URL? {
    self.groupStoreDirectory?.appending(path: Self.cleanupPendingMarkerName)
  }

  var migrationFailedMarkerURL: URL? {
    self.groupSupportDirectory?.appending(path: Self.migrationFailedMarkerName)
  }

  /// 옛 위치의 항목 (네 이름).
  var legacyItemURLs: [URL] {
    Self.storeItemNames.map { self.legacyDirectory.appending(path: $0) }
  }

  /// `bundle` 의 Info.plist 키로 App Group ID 를 읽어 컨테이너를 찾는다. 키가 없거나 비었거나 컨테이너 URL 이 nil 이면
  /// (entitlement 가 없는 서명 안 한 빌드) `groupSupportDirectory` 가 nil 이다. ID 를 하드코딩하지 않는 이유: entitlement 와
  /// 어긋나면 그룹 URL 이 nil 이 되어 조용히 옛 저장소에 남는 실패가 생기므로, Tuist 한 곳에서 둘을 함께 만든다.
  static func live(bundle: Bundle = .main) -> DDayStoreLocation {
    let legacyDirectory = URL.applicationSupportDirectory
    guard let groupID = bundle.object(forInfoDictionaryKey: Self.infoPlistKey) as? String,
          !groupID.isEmpty,
          let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupID)
    else {
      return DDayStoreLocation(legacyDirectory: legacyDirectory, groupSupportDirectory: nil)
    }
    return DDayStoreLocation(
      legacyDirectory: legacyDirectory,
      groupSupportDirectory: container.appending(path: "Library/Application Support", directoryHint: .isDirectory)
    )
  }
}

extension URL {
  /// 파일·폴더가 있는지 (경로 문자열은 퍼센트 인코딩 없이).
  var fileExists: Bool {
    FileManager.default.fileExists(atPath: self.path(percentEncoded: false))
  }
}
