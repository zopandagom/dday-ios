import Foundation
import os
import SwiftData

/// 열기 전에 어느 저장소 파일을 열지 정하고, 필요하면 옛 저장소(앱 컨테이너)를 App Group 으로 옮긴다.
///
/// 동기로 돈다: 앱 열기 클로저가 `DDayContainerCache`(actor, 안에 await 없음) 안에서 부르므로 동시에 온 첫 호출들은
/// 줄 서고 첫 호출만 옮긴다. 던지지 않는다: 커밋 전 실패는 옛 저장소로 바꾸고 실패 표시와 로그를 남긴다 (다음 실행이
/// 다시 한다). 커밋(폴더 이름 바꾸기) 뒤에는 옛 위치로 돌아가지 않는다: 그룹 저장소 파일이 있으면 그룹, 없으면 열 곳이
/// 없다(`commitNotVisible`, URL nil).
///
/// 상태 (G 그룹 있음, N 그룹 `DDay.store` 있음, M 이전 표시 있음, L 옛 `DDay.store` 있음):
/// - ¬G: 아무것도 옮기거나 지우지 않고 옛 위치.
/// - G·N·M: 실패 표시를 지우고 남은 옛 항목을 지운다 (`removeLegacyItems`). 그룹.
/// - G·N·¬M: 실패 표시를 지우고 옛 항목은 남긴다 (검증된 이전으로 생긴 그룹 저장소가 아니다). 그룹.
/// - G·¬N·¬L: 새 설치. 남은 준비 폴더와 저장소 없는 `DDayStore/` 를 지우고 다시 만든다. 옛 파편은 지우지 않는다. 그룹.
/// - G·¬N·L: 이전 (복사 → 검증 → 이전 표시 → 커밋 자리 비우기 → 폴더 이름 바꾸기(커밋)). 그 뒤 그룹 저장소 파일이
///   보이면 G·N 행처럼 연다 (이전 표시가 보일 때만 옛 항목 삭제). 이름 바꾸기가 돌아왔는데 저장소 파일이 안 보이면 아무것도
///   열지 않는다 (`commitNotVisible`). 커밋 전 실패면 옛 위치 (D5).
///
/// 불변식 D (데이터 삭제):
/// - D1. 옛 항목은 그룹 `DDay.store` 와 이전 표시가 **둘 다 있을 때만** 지운다. 지우기 직전에 파일 존재로 다시 확인한다.
/// - D2. 옛 항목을 지우는 곳은 `removeLegacyItems` 하나뿐이고(`openExistingGroup` 만 부른다: G·N 행과 커밋 뒤), 첫 줄에서
///   D1 을 다시 확인한다.
/// - D3. `DDayStore/` 는 그 안에 `DDay.store` 가 없을 때만 지운다. 준비 폴더는 옛 저장소를 건드리기 전 단계에서만 지운다.
/// - D4. `DDay.store` → `-wal` → `-shm` → `.DDay_SUPPORT` 순서로 지우고, 하나라도 남으면 이전 표시를 남겨 다음 실행이
///   이어서 지운다.
/// - D5. 이전을 시도한 실행이 옛 위치를 여는 것은 커밋 전 실패이고, 그 결정 직전에 그룹 `DDay.store` 가 없을 때뿐이다.
///   그래서 옛 위치에 쓴 것은 늘 다음 이전의 복사에 들어간다 (그룹 `DDay.store` 는 이전 커밋이나 ¬L 새 설치만 만든다).
///
/// 로그는 결과 종류·단계 이름·에러 타입 이름만 (경로·id 없음, PRODUCT §1).
enum DDayStoreMigration {
  enum Outcome: Equatable, Sendable {
    /// 그룹 저장소를 연다. `migrated` 는 이번 실행에 옮겼는지.
    case group(migrated: Bool)
    /// 그룹이 없어 옛 위치를 연다.
    case legacyGroupUnavailable
    /// 커밋 전에 이전이 실패해 이번 실행은 옛 위치를 연다.
    case legacyMigrationFailed
    /// 커밋(이름 바꾸기)은 돌아왔지만 그룹 저장소 파일이 보이지 않는다. 옛 위치도 그룹도 열지 않는다 (URL nil. Impl 은
    /// 그 호출을 `.loadFailed` 로). 다음 호출이 `resolve` 를 다시 하고, 계속 안 보이면 호출마다 이전을 처음부터 다시 하는
    /// 비용을 받아들인다.
    case commitNotVisible
  }

  /// 파일 작업. 테스트가 실패를 넣는 곳이다.
  struct Steps: Sendable {
    var copyItem: @Sendable (_ from: URL, _ to: URL) throws -> Void
    var verify: @Sendable (_ legacy: URL, _ staged: URL) throws -> Void
    /// 커밋 (준비 폴더 → `DDayStore/`).
    var moveItem: @Sendable (_ from: URL, _ to: URL) throws -> Void
    /// 옛 항목 하나 삭제 (`removeLegacyItems` 에서만 부른다).
    var removeLegacyItem: @Sendable (_ url: URL) throws -> Void

    static let live = Steps(
      copyItem: { try FileManager.default.copyItem(at: $0, to: $1) },
      verify: { try DDayStoreMigration.verifyCopy(legacy: $0, staged: $1) },
      moveItem: { try FileManager.default.moveItem(at: $0, to: $1) },
      removeLegacyItem: { try FileManager.default.removeItem(at: $0) }
    )
  }

  /// 이전 단계 실패. 이름이 로그에 남는다.
  enum MigrationError: Error {
    /// 검증에서 행 수나 외부 저장 파일 이름이 다르다.
    case verificationMismatch
    /// 커밋할 자리에 이미 그룹 저장소 파일이 있다 (정상 흐름에 없다).
    case targetOccupied
    /// 커밋 뒤 그룹 저장소 파일이 보이지 않아 열지 않는다 (Impl 열기 클로저가 던진다).
    case commitNotVisible
  }

  private static let logger = Logger(subsystem: "com.zopandagom.dday", category: "DDayStore")

  /// 열 저장소 파일 URL 과 결과. 던지지 않는다. URL 은 `commitNotVisible` 일 때만 nil 이다 (열 곳이 없다).
  static func resolve(_ location: DDayStoreLocation, steps: Steps = .live) -> (url: URL?, outcome: Outcome) {
    guard let groupSupport = location.groupSupportDirectory,
          let groupDirectory = location.groupStoreDirectory,
          let groupURL = location.groupStoreURL,
          let cleanupMarker = location.cleanupPendingMarkerURL
    else {
      self.logger.info("DDayStore location legacyGroupUnavailable")
      return (location.legacyStoreURL, .legacyGroupUnavailable)
    }

    if groupURL.fileExists {
      return self.openExistingGroup(
        location, groupURL: groupURL, cleanupMarker: cleanupMarker, steps: steps, migrated: false
      )
    }

    if !location.legacyStoreURL.fileExists {
      self.prepareNewStore(location, groupSupport: groupSupport, groupDirectory: groupDirectory)
      return (groupURL, .group(migrated: false))
    }

    do {
      try self.migrate(
        location, groupSupport: groupSupport, groupDirectory: groupDirectory, groupURL: groupURL, steps: steps
      )
    } catch {
      // D5: 던졌어도 그룹 저장소 파일이 있으면 커밋된 것으로 보고 옛 위치로 가지 않는다 (`moveItem` 이 던졌지만 옮겨진
      // 경우 등. 같은 볼륨 이름 바꾸기의 원자성을 전제로 한다: 옮겨졌으면 준비 폴더 전체가 옮겨졌다).
      guard !groupURL.fileExists else {
        self.logger.error("DDayStore location committedDespiteError")
        return self.openExistingGroup(
          location, groupURL: groupURL, cleanupMarker: cleanupMarker, steps: steps, migrated: true
        )
      }
      self.writeFailureMarker(location)
      self.logger.error("DDayStore location legacyMigrationFailed")
      return (location.legacyStoreURL, .legacyMigrationFailed)
    }
    // 커밋됨 (`moveItem` 이 돌아옴). 여기서부터 옛 위치로 가지 않는다.
    guard groupURL.fileExists else {
      // 그룹을 SwiftData 로 열면 빈 저장소를 만들어(옆에 이전 표시가 있으면 다음 실행이 옛 저장소를 지운다) 열지 않는다.
      // 옛 위치도 열지 않는다. 준비 폴더가 남았으면 지운다 (옛 저장소는 아직 건드리지 않았다, D3). `DDayStore/` 는 다음
      // 이전의 6단계가 D3 조건으로 지운다.
      self.removeStagingDirectories(in: groupSupport)
      self.writeFailureMarker(location)
      self.logger.error("DDayStore location commitNotVisible")
      return (nil, .commitNotVisible)
    }
    if !cleanupMarker.fileExists {
      self.logger.error("DDayStore location cleanupMarkerNotVisible")
    }
    self.logger.info("DDayStore location migrated")
    return self.openExistingGroup(
      location, groupURL: groupURL, cleanupMarker: cleanupMarker, steps: steps, migrated: true
    )
  }

  /// 새 설치. 옛 파편(`DDay.store` 없는 `-wal` 등)은 지우지 않는다 (D1).
  private static func prepareNewStore(_ location: DDayStoreLocation, groupSupport: URL, groupDirectory: URL) {
    self.removeStagingDirectories(in: groupSupport)
    do {
      try self.removeGroupDirectoryWithoutStore(location)
      try FileManager.default.createDirectory(at: groupDirectory, withIntermediateDirectories: true)
    } catch {
      // SwiftData 열기가 실패해 `.loadFailed` 로 이어진다 (다음 호출이 다시 연다).
      self.logFailure("prepareNewStore", error)
    }
    self.removeFailureMarker(location)
    self.logger.info("DDayStore location newGroupStore")
  }

  /// G·N 행 (그리고 커밋 뒤): 실패 표시를 지우고, 이전 표시가 있으면 옛 항목을 지운다(D1 재확인은 `removeLegacyItems`).
  /// 이전 표시가 없으면 옛 항목은 남긴다 (검증된 이전과 함께 커밋된 표시가 아니다). 그룹을 연다.
  private static func openExistingGroup(
    _ location: DDayStoreLocation,
    groupURL: URL,
    cleanupMarker: URL,
    steps: Steps,
    migrated: Bool
  ) -> (url: URL?, outcome: Outcome) {
    self.removeFailureMarker(location)
    if cleanupMarker.fileExists {
      self.removeLegacyItems(location, steps: steps)
    } else if location.legacyItemURLs.contains(where: \.fileExists) {
      // 새 설치 뒤 옛 빌드가 옛 위치에 쓴 경우나, 커밋 뒤 이전 표시만 안 보이는 경우. 지우지 않는다.
      self.logger.info("DDayStore location legacyKept")
    }
    return (groupURL, .group(migrated: migrated))
  }

  /// 옛·준비 저장소를 각각 열어 네 모델의 행 수가 같고 `.DDay_SUPPORT/_EXTERNAL_DATA` 파일 이름 집합이 같은지 본다.
  /// 다르면 `MigrationError.verificationMismatch`, 열거나 세지 못하면 그 에러.
  ///
  /// 쓰기 가능으로 연다: 옛 개발용 저장소가 경량 마이그레이션이 필요하면 읽기 전용으로는 열 수 없다 (복사 뒤라 옛 파일이
  /// 바뀌어도 괜찮다). 컨테이너·컨텍스트는 `countRows(at:)` 의 지역 값이고 `autoreleasepool` 안에서 놓으므로, 돌아온 뒤에는
  /// 검증 때 연 연결이 남지 않아 커밋(이름 바꾸기)·옛 항목 삭제·본 저장소 열기와 겹치지 않는다. 파일 크기·시각 API 는
  /// 쓰지 않는다 (PRODUCT §2 "개인정보 매니페스트").
  static func verifyCopy(legacy: URL, staged: URL) throws {
    let legacyCounts = try autoreleasepool { try self.countRows(at: legacy) }
    let stagedCounts = try autoreleasepool { try self.countRows(at: staged) }
    guard legacyCounts == stagedCounts,
          try self.externalDataNames(besideStore: legacy) == self.externalDataNames(besideStore: staged)
    else {
      throw MigrationError.verificationMismatch
    }
  }

  /// 옛 항목을 지운다 (D1~D4). 그룹 `DDay.store` 와 이전 표시가 지금 둘 다 있을 때만 지우고, 아니면 아무것도 지우지 않는다.
  /// 항목 삭제 실패는 로그만 남긴다. 모두 없어졌을 때만 이전 표시를 지운다.
  static func removeLegacyItems(_ location: DDayStoreLocation, steps: Steps) {
    guard let groupURL = location.groupStoreURL,
          let cleanupMarker = location.cleanupPendingMarkerURL,
          groupURL.fileExists,
          cleanupMarker.fileExists
    else {
      self.logger.error("DDayStore removeLegacyItems skipped: target not verified")
      return
    }
    for url in location.legacyItemURLs where url.fileExists {
      do {
        try steps.removeLegacyItem(url)
      } catch {
        self.logFailure("removeLegacyItem", error)
      }
    }
    guard !location.legacyItemURLs.contains(where: \.fileExists) else {
      self.logger.error("DDayStore removeLegacyItems incomplete")
      return
    }
    do {
      try FileManager.default.removeItem(at: cleanupMarker)
    } catch {
      self.logFailure("removeCleanupMarker", error)
    }
  }

  // MARK: - 이전

  /// 이전 1~7 단계 (7 = 커밋). 돌아오면 `moveItem` 이 돌아온 것이고(커밋됨), 던지면 그 전에 실패했거나 `moveItem` 이
  /// 던진 것이다 (커밋 여부는 `resolve` 가 그룹 저장소 파일로 다시 본다, D5). 실패하면 준비 폴더가 남았으면 지우고
  /// (옛 저장소는 아직 원본, D3) 던진다. 옛 항목은 지우지 않는다.
  private static func migrate(
    _ location: DDayStoreLocation,
    groupSupport: URL,
    groupDirectory: URL,
    groupURL: URL,
    steps: Steps
  ) throws {
    let fileManager = FileManager.default
    var step = "createGroupDirectory"
    var staging: URL?
    do {
      // 1. 그룹 폴더, 남은 준비 폴더 정리.
      try fileManager.createDirectory(at: groupSupport, withIntermediateDirectories: true)
      self.removeStagingDirectories(in: groupSupport)
      // 2. 준비 폴더.
      step = "createStaging"
      let stagingDirectory = groupSupport.appending(
        path: DDayStoreLocation.stagingPrefix + UUID().uuidString,
        directoryHint: .isDirectory
      )
      try fileManager.createDirectory(at: stagingDirectory, withIntermediateDirectories: false)
      staging = stagingDirectory
      // 3. 복사 (있는 항목만, `DDay.store` 는 늘 있다).
      step = "copy"
      for name in DDayStoreLocation.storeItemNames {
        let source = location.legacyDirectory.appending(path: name)
        if source.fileExists {
          try steps.copyItem(source, stagingDirectory.appending(path: name))
        }
      }
      // 4. 검증.
      step = "verify"
      try steps.verify(location.legacyStoreURL, stagingDirectory.appending(path: DDayStoreLocation.storeFileName))
      // 5. 이전 표시 (검증된 파일과 함께 커밋된다).
      step = "writeCleanupMarker"
      try Data().write(to: stagingDirectory.appending(path: DDayStoreLocation.cleanupPendingMarkerName))
      // 6. 커밋 자리 비우기: 저장소 없는 `DDayStore/`(빈 폴더·파편)만 지운다 (D3).
      step = "clearTarget"
      if groupURL.fileExists {
        throw MigrationError.targetOccupied
      }
      try self.removeGroupDirectoryWithoutStore(location)
      // 7. 커밋 (같은 볼륨 이름 바꾸기).
      step = "commit"
      try steps.moveItem(stagingDirectory, groupDirectory)
      staging = nil
    } catch {
      self.logFailure("migrate \(step)", error)
      if let staging, staging.fileExists {
        try? fileManager.removeItem(at: staging)
      }
      throw error
    }
  }

  /// `DDayStore/` 안에 `DDay.store` 가 없을 때만 그 폴더를 지운다 (D3). 저장소가 있으면 아무것도 하지 않는다.
  private static func removeGroupDirectoryWithoutStore(_ location: DDayStoreLocation) throws {
    guard let groupDirectory = location.groupStoreDirectory,
          let groupURL = location.groupStoreURL,
          groupDirectory.fileExists,
          !groupURL.fileExists
    else { return }
    try FileManager.default.removeItem(at: groupDirectory)
  }

  /// 남은 `DDayStore.staging-*` 폴더를 지운다 (실패 무시). 옛 저장소를 건드리기 전 단계에서만 부른다 (D3).
  private static func removeStagingDirectories(in groupSupport: URL) {
    guard let names = try? FileManager.default.contentsOfDirectory(atPath: groupSupport.path(percentEncoded: false))
    else { return }
    for name in names where name.hasPrefix(DDayStoreLocation.stagingPrefix) {
      try? FileManager.default.removeItem(at: groupSupport.appending(path: name))
    }
  }

  // MARK: - 실패 표시

  private static func writeFailureMarker(_ location: DDayStoreLocation) {
    guard let groupSupport = location.groupSupportDirectory, let marker = location.migrationFailedMarkerURL else {
      return
    }
    do {
      try FileManager.default.createDirectory(at: groupSupport, withIntermediateDirectories: true)
      try Data().write(to: marker)
    } catch {
      self.logFailure("writeFailureMarker", error)
    }
  }

  private static func removeFailureMarker(_ location: DDayStoreLocation) {
    guard let marker = location.migrationFailedMarkerURL, marker.fileExists else { return }
    do {
      try FileManager.default.removeItem(at: marker)
    } catch {
      self.logFailure("removeFailureMarker", error)
    }
  }

  // MARK: - 검증

  /// 네 모델의 행 수.
  struct Counts: Equatable {
    var dDays: Int
    var photos: Int
    var folders: Int
    var metas: Int
  }

  /// 그 저장소를 열어 행을 센다. 컨테이너·컨텍스트는 이 함수 밖으로 나가지 않는다.
  private static func countRows(at url: URL) throws -> Counts {
    let container = try DDayStoreClientImpl.makeContainer(url: url)
    let context = ModelContext(container)
    context.autosaveEnabled = false
    return try Counts(
      dDays: context.fetchCount(FetchDescriptor<DDayRecord>()),
      photos: context.fetchCount(FetchDescriptor<DDayPhotoRecord>()),
      folders: context.fetchCount(FetchDescriptor<DDayFolderRecord>()),
      metas: context.fetchCount(FetchDescriptor<DDayStoreMetaRecord>())
    )
  }

  /// 저장소 옆 `.DDay_SUPPORT/_EXTERNAL_DATA` 의 파일 이름 집합. 폴더가 없으면 빈 집합.
  private static func externalDataNames(besideStore storeURL: URL) throws -> Set<String> {
    let directory = storeURL.deletingLastPathComponent().appending(path: ".DDay_SUPPORT/_EXTERNAL_DATA")
    guard directory.fileExists else { return [] }
    return try Set(FileManager.default.contentsOfDirectory(atPath: directory.path(percentEncoded: false)))
  }

  private static func logFailure(_ operation: String, _ error: any Error) {
    self.logger.error(
      "DDayStore \(operation, privacy: .public) failed: \(String(describing: type(of: error)), privacy: .public)"
    )
  }
}
