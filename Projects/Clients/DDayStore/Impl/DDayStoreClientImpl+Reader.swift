import Core
import DDayStoreInterface
import Foundation
import SwiftData

/// 위젯용 읽기 전용 입구와 `DDayStoreReader` 메서드.
///
/// 읽기 전용 입구는 그룹 저장소 파일이 있을 때만 `allowsSave: false` 로 연다 (파일이 없거나 그룹이 없으면 열기를 시도하지
/// 않고 `.loadFailed`, 실패는 기억하지 않아 다음 호출이 다시 본다). 기본 폴더를 만들지 않고 옛 저장소를 옮기지 않는다.
/// `DDayStoreReader` 로만 돌려주므로 쓰기 메서드를 부를 수 없다.
public extension DDayStoreClientImpl {
  /// 위젯: App Group 저장소를 읽기 전용으로 연다.
  static func sharedReader() -> any DDayStoreReader {
    self.sharedReader(location: .live())
  }

  /// `fetchAll` 과 같은 매핑·순서·건너뛰기 규칙이되 썸네일을 읽지 않는다 (`photo` 는 늘 nil).
  @concurrent
  func fetchAllWithoutPhotos() async throws(DDayStoreError) -> [DDay] {
    let context = try await self.makeContext()
    var descriptor = FetchDescriptor<DDayRecord>()
    descriptor.propertiesToFetch = Self.propertiesWithoutThumbnail
    let records: [DDayRecord]
    do {
      records = try context.fetch(descriptor)
    } catch {
      Self.logFailure("fetchAllWithoutPhotos", error)
      throw DDayStoreError.loadFailed
    }
    let folderIDs = try Self.readableFolderIDs(in: context, operation: "fetchAllWithoutPhotos")
    return Self.dDays(from: records, folderIDs: folderIDs, includesPhoto: false)
  }

  /// 그 디데이의 썸네일 (사진 id 가 없으면 nil). 없는 id `.notFound`, 열기·읽기 실패 `.loadFailed`.
  @concurrent
  func fetchThumbnail(id: UUID) async throws(DDayStoreError) -> Data? {
    let context = try await self.makeContext()
    guard let record = try Self.fetchRecord(id: id, in: context, operation: "fetchThumbnail") else {
      throw DDayStoreError.notFound
    }
    guard record.photoID != nil else { return nil }
    return record.photoThumbnail
  }

  /// 보관한 위치의 실패 표시가 있는지. 위치나 그룹이 없으면 false. 저장소를 열지 않는다.
  @concurrent
  func isMigrationFailed() async -> Bool {
    self.location?.migrationFailedMarkerURL?.fileExists ?? false
  }
}

extension DDayStoreClientImpl: DDayStoreReader {
  /// 읽기 전용 열기 실패 (Impl 안에서 `.loadFailed` 로 바뀐다).
  enum SharedReadError: Error {
    case groupUnavailable
    case storeMissing
  }

  /// 읽기 전용 모드 내부 입구 (테스트가 임시 폴더 위치를 주입한다).
  static func sharedReader(location: DDayStoreLocation) -> any DDayStoreReader {
    DDayStoreClientImpl(
      location: location,
      openContainer: {
        guard let url = location.groupStoreURL else { throw SharedReadError.groupUnavailable }
        // 파일이 없으면 열기를 시도하지 않는다 (만들지 않고, Core Data 오류 로그도 없다).
        guard url.fileExists else { throw SharedReadError.storeMissing }
        return try DDayStoreClientImpl.makeContainer(url: url, allowsSave: false)
      },
      prepare: { _ in false }
    )
  }

  /// `fetchAllWithoutPhotos` 가 읽는 속성: `DDayRecord` 의 `photoThumbnail` 밖 전부.
  static var propertiesWithoutThumbnail: [PartialKeyPath<DDayRecord>] { [
    \.id, \.title,
    \.dateKind, \.dateYear, \.dateMonth, \.dateDay, \.dateIsLeapMonth,
    \.repeatRule, \.countingStyle, \.countingIncludesStartDay,
    \.reminderIsEnabled, \.reminderDaysBefore, \.reminderDisabledDaysBefore, \.reminderDDayIsEnabled,
    \.reminderEveryHundredDays, \.reminderHundredDayDaysBefore,
    \.reminderAnniversaries, \.reminderAnniversaryDaysBefore,
    \.reminderHour, \.reminderMinute,
    \.createdAt, \.updatedAt,
    \.photoID, \.folderID, \.showsAge,
    \.timelineShowsHundredDays, \.timelineShowsAnniversaries,
  ] }
}
