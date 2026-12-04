import Core
import DDayStoreInterface
import DDayStoreTesting
import Foundation
import Testing
@testable import DDayStoreImpl

/// 위젯용 읽기 전용 입구(`sharedReader`)와 `DDayStoreReader` 메서드.
struct DDayStoreSharedReadTests {
  /// Reader 메서드 하나를 부른다 (arguments 로 네 메서드를 같은 검사에 돌린다).
  enum ReadOperation: String, CaseIterable, Sendable {
    case fetchAllWithoutPhotos
    case fetchFolders
    case fetchPhoto
    case fetchThumbnail

    func run(on reader: any DDayStoreReader) async throws(DDayStoreError) {
      switch self {
      case .fetchAllWithoutPhotos:
        _ = try await reader.fetchAllWithoutPhotos()
      case .fetchFolders:
        _ = try await reader.fetchFolders()
      case .fetchPhoto:
        _ = try await reader.fetchPhoto(id: Sample.id(1))
      case .fetchThumbnail:
        _ = try await reader.fetchThumbnail(id: Sample.id(1))
      }
    }
  }

  /// 기본 폴더를 만들지 않고 그 경로에 저장소 파일을 만든다.
  private static func createStoreWithoutDefaultFolders(at url: URL) async throws {
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    let store = DDayStoreClientImpl(
      openContainer: { try DDayStoreClientImpl.makeContainer(url: url) },
      prepare: { _ in false }
    )
    _ = try await store.fetchAll()
  }

  @Test("그룹 저장소 파일이 없으면 loadFailed 이고 파일을 만들지 않는다", arguments: ReadOperation.allCases)
  func missingStore(operation: ReadOperation) async throws {
    let temp = try TemporaryStoreLocation()
    defer { temp.remove() }
    let reader = DDayStoreClientImpl.sharedReader(location: temp.location)

    await #expect(throws: DDayStoreError.loadFailed) {
      try await operation.run(on: reader)
    }

    #expect(!temp.groupStoreURL.fileExists)
    #expect(!temp.groupDirectory.fileExists)
  }

  @Test("그룹이 없으면 loadFailed", arguments: ReadOperation.allCases)
  func groupUnavailable(operation: ReadOperation) async throws {
    let temp = try TemporaryStoreLocation(hasGroup: false)
    defer { temp.remove() }
    let reader = DDayStoreClientImpl.sharedReader(location: temp.location)

    await #expect(throws: DDayStoreError.loadFailed) {
      try await operation.run(on: reader)
    }
  }

  @Test("기본 폴더 없는 저장소를 읽기 전용으로 읽으면 폴더 0개 그대로다 (만들지 않는다)")
  func doesNotCreateDefaultFolders() async throws {
    let temp = try TemporaryStoreLocation()
    defer { temp.remove() }
    try await Self.createStoreWithoutDefaultFolders(at: temp.groupStoreURL)
    let reader = DDayStoreClientImpl.sharedReader(location: temp.location)

    #expect(try await reader.fetchFolders().isEmpty)
    #expect(try await reader.fetchAllWithoutPhotos().isEmpty)

    let writer = DDayStoreClientImpl(
      openContainer: { [url = temp.groupStoreURL] in try DDayStoreClientImpl.makeContainer(url: url) },
      prepare: { _ in false }
    )
    #expect(try await writer.fetchFolders().isEmpty)
  }

  @Test("파일이 없어 실패한 뒤 파일이 생기면 다음 호출은 성공한다 (실패를 기억하지 않는다)")
  func retriesAfterStoreAppears() async throws {
    let temp = try TemporaryStoreLocation()
    defer { temp.remove() }
    let reader = DDayStoreClientImpl.sharedReader(location: temp.location)
    await #expect(throws: DDayStoreError.loadFailed) {
      _ = try await reader.fetchAllWithoutPhotos()
    }

    try await Self.createStoreWithoutDefaultFolders(at: temp.groupStoreURL)

    #expect(try await reader.fetchAllWithoutPhotos().isEmpty)
  }

  @Test("같은 파일의 쓰기 Impl 이 저장한 뒤 읽기 전용 Impl 이 새 행을 본다")
  func readerSeesWriterChanges() async throws {
    let temp = try TemporaryStoreLocation()
    defer { temp.remove() }
    let writer = DDayStoreClientImpl(location: temp.location)
    _ = try await writer.fetchAll()
    let reader = DDayStoreClientImpl.sharedReader(location: temp.location)
    #expect(try await reader.fetchAllWithoutPhotos().isEmpty)

    let added = try await writer.add(Sample.draft("새 디데이"))

    #expect(try await reader.fetchAllWithoutPhotos().map(\.id) == [added.id])
    #expect(try await reader.fetchFolders() == writer.fetchFolders())
  }

  @Test("fetchAllWithoutPhotos 는 fetchAll 과 같은 순서·값이고 사진만 nil, fetchThumbnail 은 목록의 썸네일과 같다")
  func readsWithoutPhotosAndThumbnail() async throws {
    let temp = try TemporaryStoreLocation()
    defer { temp.remove() }
    let writer = DDayStoreClientImpl(location: temp.location)
    _ = try await writer.add(Sample.draft("사진", photo: .replace(Sample.cardPhoto(seed: 1))))
    _ = try await writer.add(Sample.draft("사진 없음"))
    _ = try await writer.add(Sample.draft("사진2", photo: .replace(Sample.cardPhoto(seed: 2))))
    _ = try await writer.add(Sample.draft("당일 포함", includesStartDay: true))
    let all = try await writer.fetchAll()
    let reader = DDayStoreClientImpl.sharedReader(location: temp.location)

    let withoutPhotos = try await reader.fetchAllWithoutPhotos()

    #expect(withoutPhotos.map(\.id) == all.map(\.id))
    #expect(withoutPhotos.allSatisfy { $0.photo == nil })
    #expect(withoutPhotos == all.map(Self.withoutPhoto))
    for dDay in all {
      #expect(try await reader.fetchThumbnail(id: dDay.id) == dDay.photo?.thumbnail)
      #expect(try await reader.fetchPhoto(id: dDay.id) == writer.fetchPhoto(id: dDay.id))
    }
    #expect(all.contains { $0.photo == nil })
    #expect(withoutPhotos.contains { $0.schedule.includesStartDay })
    await #expect(throws: DDayStoreError.notFound) {
      _ = try await reader.fetchThumbnail(id: Sample.id(99))
    }
  }

  @Test("isMigrationFailed 는 보관한 위치의 실패 표시를 본다", arguments: [true, false])
  func isMigrationFailedReadsMarker(hasMarker: Bool) async throws {
    let temp = try TemporaryStoreLocation()
    defer { temp.remove() }
    if hasMarker {
      try FileManager.default.createDirectory(at: temp.groupSupport, withIntermediateDirectories: true)
      try Data().write(to: temp.failureMarker)
    }

    #expect(await DDayStoreClientImpl.sharedReader(location: temp.location).isMigrationFailed() == hasMarker)
    #expect(await DDayStoreClientImpl(location: temp.location).isMigrationFailed() == hasMarker)
  }

  @Test("isMigrationFailed 는 그룹이 없으면 false")
  func isMigrationFailedWithoutGroup() async throws {
    let temp = try TemporaryStoreLocation(hasGroup: false)
    defer { temp.remove() }

    #expect(await DDayStoreClientImpl.sharedReader(location: temp.location).isMigrationFailed() == false)
  }

  @Test("이전에 실패해 옛 저장소로 연 앱 Impl 은 같은 위치의 실패 표시를 본다")
  func isMigrationFailedAfterFailedOpen() async throws {
    let temp = try TemporaryStoreLocation()
    defer { temp.remove() }
    try await LegacySeed.fill(at: temp.location.legacyStoreURL)
    var steps = DDayStoreMigration.Steps.live
    steps.copyItem = { _, _ in throw StepError() }
    let store = DDayStoreClientImpl(location: temp.location, steps: steps)
    #expect(await store.isMigrationFailed() == false)

    #expect(try await store.fetchAll().count == 3)

    #expect(await store.isMigrationFailed() == true)
  }

  private static func withoutPhoto(_ dDay: DDay) -> DDay {
    DDay(
      id: dDay.id,
      title: dDay.title,
      schedule: dDay.schedule,
      reminder: dDay.reminder,
      createdAt: dDay.createdAt,
      updatedAt: dDay.updatedAt,
      photo: nil,
      folderID: dDay.folderID,
      showsAge: dDay.showsAge,
      timelineFilter: dDay.timelineFilter
    )
  }
}

/// Fake 의 `DDayStoreReader` 메서드.
extension DDayStoreClientFakeTests {
  @Test("Fake fetchAllWithoutPhotos 는 fetchAll 에서 사진만 nil, fetchThumbnail 은 저장된 썸네일")
  func fakeReaderReads() async throws {
    let store = DDayStoreClientFake(now: TestClock().next)
    let withPhoto = try await store.add(Sample.draft("사진", photo: .replace(Sample.cardPhoto(seed: 3))))
    let plain = try await store.add(Sample.draft("사진 없음"))

    let all = try await store.fetchAll()
    let withoutPhotos = try await store.fetchAllWithoutPhotos()

    #expect(withoutPhotos.map(\.id) == all.map(\.id))
    #expect(withoutPhotos.allSatisfy { $0.photo == nil })
    #expect(withoutPhotos.map(\.title) == all.map(\.title))
    #expect(try await store.fetchThumbnail(id: withPhoto.id) == Sample.cardPhoto(seed: 3).thumbnail)
    #expect(try await store.fetchThumbnail(id: plain.id) == nil)
    await #expect(throws: DDayStoreError.notFound) {
      _ = try await store.fetchThumbnail(id: Sample.id(99))
    }
  }

  @Test("Fake Reader 메서드도 failNextCall 로 처음에 실패하고, isMigrationFailed 는 던지지 않고 넣은 에러를 쓰지 않는다")
  func fakeReaderFailNextCall() async throws {
    let store = DDayStoreClientFake(now: TestClock().next)
    let added = try await store.add(Sample.draft(photo: .replace(Sample.cardPhoto())))

    store.failNextCall(with: .loadFailed)
    await #expect(throws: DDayStoreError.loadFailed) {
      _ = try await store.fetchAllWithoutPhotos()
    }
    store.failNextCall(with: .loadFailed)
    await #expect(throws: DDayStoreError.loadFailed) {
      _ = try await store.fetchThumbnail(id: added.id)
    }

    store.failNextCall(with: .loadFailed)
    #expect(await store.isMigrationFailed() == false)
    // 넣은 에러는 다음 호출이 쓴다.
    await #expect(throws: DDayStoreError.loadFailed) {
      _ = try await store.fetchAllWithoutPhotos()
    }
  }

  @Test("Fake migrationFailed 를 바꾸면 isMigrationFailed 가 그 값이다")
  func fakeMigrationFailed() async {
    let store = DDayStoreClientFake()
    #expect(await store.isMigrationFailed() == false)

    store.migrationFailed = true

    #expect(await store.isMigrationFailed() == true)
    #expect(store.migrationFailed)
  }
}
