import Core
import DDayStoreInterface
import Foundation
import os
import SwiftData

/// SwiftData 로 디데이를 기기 안에만 저장한다.
///
/// - 위치: 앱과 위젯이 함께 쓰는 App Group 컨테이너의 `Library/Application Support/DDayStore/DDay.store` (기기 안).
///   앱 입구(`init(didChange:)`)는 처음 열 때 옛 위치(앱 Application Support 의 `DDay.store`)의 저장소를 옮기고
///   (`DDayStoreMigration`. 커밋 전에 실패하면 이번 실행은 옛 위치, 커밋 뒤 그룹 저장소 파일이 안 보이면 그 호출은
///   `.loadFailed`), 그룹이 없는 빌드(entitlement 없음)는 옛 위치를 그대로 쓴다.
///   위젯 입구(`sharedReader()`)는 그룹 저장소를 읽기 전용으로 열고 옮기거나 기본 폴더를 만들지 않는다
///   (`DDayStoreClientImpl+Reader`).
/// - 변경 알림: 쓰기 save 가 성공할 때마다, 기본 폴더를 실제로 만든 save 뒤, 이전을 마쳤거나 실패했을 때(커밋 뒤
///   저장소 파일이 안 보인 경우 포함) 주입한 `didChange` 를 부른다 (App 이 위젯 새로고침을 넣는다. 부르는 스레드는
///   정하지 않는다). 실패·`.notFound`·읽기에서는 부르지 않는다.
/// - 메서드마다 자기 `ModelContext` 를 만들고(자동 저장 끔) 명시적 `save()` 한 번으로 저장한다. 저장에 실패하면
///   `rollback()` 해서 이 호출의 변경은 하나도 남지 않는다.
/// - 저장소(컨테이너)는 처음 쓰는 호출에서 `DDayContainerCache` 로 열고 준비한다(기본 폴더 만들기,
///   `DDayDefaultFolders`). 열거나 준비하지 못하면 그 호출이 `.loadFailed` 를 던지고, 실패는 기억하지 않아 다음 호출이
///   다시 연다. 열고 준비한 컨테이너는 캐시한다.
/// - 가변 상태는 컨테이너 캐시(actor)뿐이고 열기 안에 await 가 없어 재진입 문제는 없다.
/// - 동시 수정은 나중에 저장한 draft 전체가 이긴다 (두 draft 가 섞이지 않음). 수정과 삭제가 겹쳐 삭제가 먼저 저장되면
///   수정은 성공을 돌려주지만 행은 삭제된 채로 남는다.
/// - 사진: 썸네일·사진 id 는 `DDayRecord` 에, 압축본은 `DDayPhotoRecord`(dDay id unique) 에 둔다. `fetchAll` 은
///   `DDayRecord` 만 읽고 압축본은 `fetchPhoto(id:)` 만 읽는다. `.replace` 는 새 사진 id 를 만들어 두 행에 같은 id 를
///   쓰고, `.remove`·삭제는 압축본 행도 지운다. 모두 그 호출의 한 `save()` 라 실패하면 옛 사진이 그대로 남는다.
///   압축본 행은 먼저 조회해 있으면 고치고 없으면 넣는다 (unique 의 조용한 upsert 에 기대지 않는다).
///   사진 읽기·쓰기는 `DDayStoreClientImpl+Photos` 에 있다.
/// - makeID 순서: `add` 는 디데이 id 를 열기 전에, 사진 id 는 시각 다음에 만든다 (`.replace` 일 때만).
///   `update` 는 `.notFound` 판정·시각 다음에 사진 id 를 만든다. `.notFound`·`.alreadyExists`·열기 실패로 끝난
///   호출은 사진 id·시각을 쓰지 않는다 (`add` 의 디데이 id 는 쓴다). Fake 도 같은 때에 부른다.
///   폴더 확인은 `add` 의 중복 확인·`update` 의 `.notFound` 판정 다음, 시각 전에 하고 id·시각을 쓰지 않는다.
///   기본 폴더 생성(준비)은 주입한 `makeID`·`now` 를 쓰지 않는다 (Fake 는 기본 폴더를 만들지 않는다).
///   폴더 쓰기: `addFolder` 는 열기·이름 검증 다음에 폴더 id 를, 중복 확인 다음에 시각을 쓴다. `updateFolder` 는
///   `.notFound`·이름 검증 다음에 시각을 쓴다. `moveFolders`·`deleteFolder` 는 id·시각을 쓰지 않는다.
///   `updateTimelineFilter` 도 id·시각을 쓰지 않는다 (보기 설정이라 `updatedAt` 그대로).
/// - 폴더: `draft.folderID` 가 없는 폴더를 가리키면 nil(미분류)로 바꿔 저장·반환한다 (행 존재로 확인). 읽기는 읽을 수
///   있는 폴더 id 집합으로 정규화한다. 읽을 수 없는 폴더 행은 쓰기가 만들 수 없는 값이라 정상 흐름에서 둘은 같다.
///   폴더 쓰기(`addFolder`·`updateFolder`·`moveFolders`·`deleteFolder`, `DDayStoreClientImpl+FolderEditing`)도 각각
///   save 한 번이다. 이름은 `FolderNameRule` 로 검증하고, 읽을 수 없는 폴더 행의 순서·읽을 수 없는 디데이 행은 지우거나
///   바꾸지 않는다 (폴더를 지우면 그 디데이 행은 미분류로 옮긴다).
/// - 기념일 목록 보기(`timelineShowsHundredDays`·`timelineShowsAnniversaries`): `DDayRecordFields` 밖이라 `add` 는 선언
///   기본값(둘 다 켜짐), `update` 의 `apply` 는 대입하지 않는다. 쓰기는 `updateTimelineFilter`
///   (`DDayStoreClientImpl+TimelineFilter`) 만 하고 이 두 필드만 대입한다.
/// - 고아 압축본: 수정과 삭제가 겹쳐 삭제가 먼저 저장되면 `.replace` 수정이 넣은 `DDayPhotoRecord` 는 짝 없는
///   고아로 남을 수 있다. 고아는 읽히지 않는다: `fetchAll` 은 압축본 모델을 읽지 않고, `fetchPhoto` 는 먼저
///   `DDayRecord` 를 찾아 없으면 `.notFound` 다. `add` 는 새 id 라 고아의 `dDayID` 와 겹치지 않고, 같은 `dDayID` 로
///   쓰는 경우(수정 `.replace`)는 조회해 덮어쓴다. 고아는 압축본 한 장(수백 KB) 저장 공간만 차지하고 정리는 하지
///   않는다 (홈 스와이프 삭제와 편집 저장이 동시에 일어나야 생기는 드문 경우).
/// - 취소는 확인하지 않는다. 시작한 작업은 끝까지 해서 반쯤 저장된 상태가 없다.
/// - 로그에는 작업 이름·에러 타입 이름·건너뛴 행 수만 남긴다 (제목·날짜·id 는 남기지 않는다, PRODUCT §1).
///   이 값들은 사용자 데이터가 아니므로 진단할 수 있게 `privacy: .public` 으로 남긴다.
public final class DDayStoreClientImpl: DDayStoreClient {
  let containerCache: DDayContainerCache
  let now: @Sendable () -> Date
  let makeID: @Sendable () -> UUID
  let didChange: @Sendable () -> Void
  /// 저장소 위치 (앱·읽기 전용 입구가 받은 값). 앱 열기·`isMigrationFailed()` 가 이 값을 쓰고 `.live()` 를 다시 부르지
  /// 않는다. 열기를 직접 주입한 테스트·촬영 모드 저장소는 nil.
  let location: DDayStoreLocation?
  static let logger = Logger(subsystem: "com.zopandagom.dday", category: "DDayStore")

  /// 앱: App Group 저장소를 쓴다 (처음 열 때 필요하면 옛 저장소를 옮기고 기본 폴더를 준비한다). 여기서는 열지 않는다:
  /// 처음 쓰는 호출에서 열고, 열지 못하면 그 호출이 `.loadFailed` 를 던진 뒤 다음 호출에서 다시 연다.
  /// `didChange` 는 쓰기 save 성공·기본 폴더 생성·이전 완료(또는 실패. 커밋 뒤 저장소 파일이 안 보인 경우 포함) 때
  /// 부른다 (부르는 스레드는 정하지 않는다).
  public convenience init(didChange: @escaping @Sendable () -> Void = {}) {
    self.init(location: .live(), didChange: didChange)
  }

  /// 앱 모드 내부 입구 (테스트가 임시 폴더 위치·`Steps` 를 주입한다). 열기 클로저와 `isMigrationFailed()` 가 같은
  /// `location` 을 쓴다.
  convenience init(
    location: DDayStoreLocation,
    steps: DDayStoreMigration.Steps = .live,
    didChange: @escaping @Sendable () -> Void = {}
  ) {
    self.init(
      location: location,
      openContainer: {
        let (url, outcome) = DDayStoreMigration.resolve(location, steps: steps)
        // 실패 때도 불러 위젯이 실패 문구로 바로 바뀌게 한다.
        switch outcome {
        case .group(migrated: true), .legacyMigrationFailed, .commitNotVisible: didChange()
        case .group(migrated: false), .legacyGroupUnavailable: break
        }
        // 커밋 뒤 그룹 저장소 파일이 안 보이면 열 곳이 없다 (옛 위치로 돌아가지 않는다). 그 호출은 `.loadFailed`.
        guard let url else { throw DDayStoreMigration.MigrationError.commitNotVisible }
        return try DDayStoreClientImpl.makeContainer(url: url)
      },
      didChange: didChange
    )
  }

  /// 가장 안쪽 입구. 테스트는 열기를 주입한다 (실패·재시도·캐시 검사, 같은 컨테이너에 행 직접 넣기).
  /// DEBUG 스크린샷 촬영 모드의 메모리 저장소(`inMemoryForScreenshots()`, `DDayStoreClientImpl+Screenshots`)도 이것으로 만든다.
  /// `prepare` 는 연 컨테이너에 한 번 하는 준비이고, 무언가를 저장했으면 true 를 돌려준다 (그때 `didChange`).
  /// 읽기 전용 입구는 `{ _ in false }` 를 넘긴다.
  init(
    location: DDayStoreLocation? = nil,
    openContainer: @escaping @Sendable () throws -> ModelContainer,
    prepare: @escaping @Sendable (ModelContainer) throws -> Bool = DDayDefaultFolders.createIfNeeded(in:),
    now: @escaping @Sendable () -> Date = Date.init,
    makeID: @escaping @Sendable () -> UUID = UUID.init,
    didChange: @escaping @Sendable () -> Void = {}
  ) {
    self.containerCache = DDayContainerCache(open: openContainer, prepare: { container in
      if try prepare(container) {
        didChange()
      }
    })
    self.now = now
    self.makeID = makeID
    self.didChange = didChange
    self.location = location
  }

  /// `isStoredInMemoryOnly` 가 true 면 메모리 저장소(컨테이너마다 따로. 테스트와 DEBUG 스크린샷 촬영 모드가 쓴다).
  /// 디스크 저장소는 `makeContainer(url:allowsSave:)` 로 연다 (위치는 `DDayStoreLocation`).
  static func makeContainer(isStoredInMemoryOnly: Bool) throws -> ModelContainer {
    try self.makeContainer(
      configuration: ModelConfiguration(isStoredInMemoryOnly: isStoredInMemoryOnly, cloudKitDatabase: .none)
    )
  }

  /// 그 파일 경로의 디스크 저장소 (앱·위젯 저장소, 이전 검증, 테스트의 임시 디스크 저장소). `allowsSave` 가 false 면
  /// 읽기 전용으로 연다 (위젯: 파일이 없으면 만들지 않고 던지며, 마이그레이션하지 않는다).
  static func makeContainer(url: URL, allowsSave: Bool = true) throws -> ModelContainer {
    try self.makeContainer(
      configuration: ModelConfiguration(url: url, allowsSave: allowsSave, cloudKitDatabase: .none)
    )
  }

  /// iCloud 동기화가 켜지지 않도록 모든 설정이 `cloudKitDatabase: .none` 을 명시한다 (기본값은 `.automatic`).
  private static func makeContainer(configuration: ModelConfiguration) throws -> ModelContainer {
    try ModelContainer(
      for: Schema(versionedSchema: DDaySchemaV1.self),
      migrationPlan: DDayMigrationPlan.self,
      configurations: configuration
    )
  }

  @concurrent
  public func fetchAll() async throws(DDayStoreError) -> [DDay] {
    let context = try await self.makeContext()
    let records: [DDayRecord]
    do {
      records = try context.fetch(FetchDescriptor<DDayRecord>())
    } catch {
      Self.logFailure("fetchAll", error)
      throw DDayStoreError.loadFailed
    }
    let folderIDs = try Self.readableFolderIDs(in: context, operation: "fetchAll")
    return Self.dDays(from: records, folderIDs: folderIDs, includesPhoto: true)
  }

  @concurrent
  public func add(_ originalDraft: DDayDraft) async throws(DDayStoreError) -> DDay {
    // id 는 열기 전에 만든다: 열기 실패(`.loadFailed`)에서도 id 를 하나 쓴 뒤 실패해 Fake 와 실패 지점이 같다.
    let id = self.makeID()
    let context = try await self.makeContext()
    // `@Attribute(.unique)` 는 같은 id 삽입을 에러 없이 덮어쓰므로(upsert) 먼저 확인한다.
    let existingCount: Int
    do {
      existingCount = try context.fetchCount(Self.descriptor(id: id))
    } catch {
      Self.logFailure("add", error)
      throw DDayStoreError.loadFailed
    }
    guard existingCount == 0 else { throw DDayStoreError.alreadyExists }
    let draft = try Self.normalizingFolder(originalDraft, in: context, operation: "add")
    let timestamp = self.now()
    let record = DDayRecord(DDayRecordMapping.fields(
      id: id,
      draft: draft,
      createdAt: timestamp,
      updatedAt: timestamp
    ))
    context.insert(record)
    // 추가에서 `.keep`·`.remove` 는 사진 없음 (새 행의 사진 필드는 nil).
    if case let .replace(cardPhoto) = draft.photo {
      try Self.writePhoto(cardPhoto, photoID: self.makeID(), to: record, in: context, operation: "add")
    }
    try self.saveAndNotify(context, operation: "add")
    return DDay(
      id: id,
      title: draft.title,
      schedule: draft.schedule,
      reminder: draft.reminder,
      createdAt: timestamp,
      updatedAt: timestamp,
      photo: DDayRecordMapping.photo(id: record.photoID, thumbnail: record.photoThumbnail),
      folderID: draft.folderID,
      showsAge: draft.showsAge,
      // 새 행의 기념일 목록 보기는 선언 기본값(둘 다 켜짐)이다.
      timelineFilter: .all
    )
  }

  @concurrent
  public func update(id: UUID, _ originalDraft: DDayDraft) async throws(DDayStoreError) -> DDay {
    let context = try await self.makeContext()
    guard let record = try Self.fetchRecord(id: id, in: context, operation: "update") else {
      throw DDayStoreError.notFound
    }
    let draft = try Self.normalizingFolder(originalDraft, in: context, operation: "update")
    let createdAt = record.createdAt
    let timestamp = self.now()
    // 읽지 못하던 행도 모든 필드를 대입해 고쳐진다. 사진 필드는 `apply` 가 건드리지 않아 `.keep` 이면 그대로다.
    record.apply(DDayRecordMapping.fields(id: id, draft: draft, createdAt: createdAt, updatedAt: timestamp))
    switch draft.photo {
    case .keep:
      break
    case let .replace(cardPhoto):
      // 사진 id 는 시각 다음에 만든다 (Fake 와 같은 때).
      try Self.writePhoto(cardPhoto, photoID: self.makeID(), to: record, in: context, operation: "update")
    case .remove:
      record.photoThumbnail = nil
      record.photoID = nil
      if let photoRecord = try Self.fetchPhotoRecord(dDayID: id, in: context, operation: "update") {
        context.delete(photoRecord)
      }
    }
    try self.saveAndNotify(context, operation: "update")
    return DDay(
      id: id,
      title: draft.title,
      schedule: draft.schedule,
      reminder: draft.reminder,
      createdAt: createdAt,
      updatedAt: timestamp,
      photo: DDayRecordMapping.photo(id: record.photoID, thumbnail: record.photoThumbnail),
      folderID: draft.folderID,
      showsAge: draft.showsAge,
      // `apply` 는 기념일 목록 보기를 건드리지 않는다 (저장된 값 그대로).
      timelineFilter: DDayRecordMapping.timelineFilter(
        hundredDays: record.timelineShowsHundredDays,
        anniversaries: record.timelineShowsAnniversaries
      )
    )
  }

  @concurrent
  public func delete(id: UUID) async throws(DDayStoreError) {
    let context = try await self.makeContext()
    // `delete(model:where:)` 는 없는 id 에도 에러가 없어 `.notFound` 를 낼 수 없으므로 찾아서 지운다.
    guard let record = try Self.fetchRecord(id: id, in: context, operation: "delete") else {
      throw DDayStoreError.notFound
    }
    // 압축본 행도 같은 save 에서 지운다 (외부 저장 파일도 이 save 에서 함께 지워진다).
    if let photoRecord = try Self.fetchPhotoRecord(dDayID: id, in: context, operation: "delete") {
      context.delete(photoRecord)
    }
    context.delete(record)
    try self.saveAndNotify(context, operation: "delete")
  }

  @concurrent
  public func fetchFolders() async throws(DDayStoreError) -> [DDayFolder] {
    let context = try await self.makeContext()
    return try Self.readableFolders(in: context, operation: "fetchFolders")
  }

  // MARK: - 내부

  /// 행 목록을 디데이로 바꿔 생성 시각 오름차순(같으면 id 문자열)으로 돌려준다. 읽을 수 없는 행은 빼고 그 수를 로그로 남긴다.
  /// `fetchAll`(사진 포함)과 `fetchAllWithoutPhotos`(사진을 읽지 않음)가 같이 쓴다. `includesPhoto` 가 false 면
  /// `photoThumbnail` 에 접근하지 않고 `photo` 는 nil 이다.
  static func dDays(from records: [DDayRecord], folderIDs: Set<UUID>, includesPhoto: Bool) -> [DDay] {
    var dDays: [DDay] = []
    var skippedCount = 0
    for record in records {
      let photo = includesPhoto
        ? DDayRecordMapping.photo(id: record.photoID, thumbnail: record.photoThumbnail)
        : nil
      let timelineFilter = DDayRecordMapping.timelineFilter(
        hundredDays: record.timelineShowsHundredDays,
        anniversaries: record.timelineShowsAnniversaries
      )
      if let dDay = DDayRecordMapping.dDay(
        from: record.fields,
        photo: photo,
        folderIDs: folderIDs,
        timelineFilter: timelineFilter
      ) {
        dDays.append(dDay)
      } else {
        skippedCount += 1
      }
    }
    if skippedCount > 0 {
      // 읽지 못한 행은 지우지 않는다 (나중 버전이 읽거나 마이그레이션할 수 있게).
      self.logger.error("DDayStore skipped \(skippedCount) unreadable rows")
    }
    return dDays.sorted { lhs, rhs in
      if lhs.createdAt != rhs.createdAt {
        return lhs.createdAt < rhs.createdAt
      }
      return lhs.id.uuidString < rhs.id.uuidString
    }
  }

  /// 모든 메서드의 첫 단계. 컨테이너를 (처음이면 열어) 받아 컨텍스트를 만든다. 열기 실패는 로그 후 `.loadFailed`.
  func makeContext() async throws(DDayStoreError) -> ModelContext {
    let container: ModelContainer
    do {
      container = try await self.containerCache.container()
    } catch {
      Self.logFailure("open", error)
      throw DDayStoreError.loadFailed
    }
    let context = ModelContext(container)
    // 실패한 변경이 나중에 자동 저장되지 않도록 끈다 (기본값 true).
    context.autosaveEnabled = false
    return context
  }

  private static func descriptor(id: UUID) -> FetchDescriptor<DDayRecord> {
    var descriptor = FetchDescriptor<DDayRecord>(predicate: #Predicate { $0.id == id })
    descriptor.fetchLimit = 1
    return descriptor
  }

  static func fetchRecord(
    id: UUID,
    in context: ModelContext,
    operation: String
  ) throws(DDayStoreError) -> DDayRecord? {
    do {
      return try context.fetch(self.descriptor(id: id)).first
    } catch {
      self.logFailure(operation, error)
      throw DDayStoreError.loadFailed
    }
  }

  /// 쓰기 메서드의 save. 성공하면 `didChange` 를 부른다 (실패하면 부르지 않는다). 쓰기 8종이 모두 이것으로 저장한다.
  func saveAndNotify(_ context: ModelContext, operation: String) throws(DDayStoreError) {
    try Self.save(context, operation: operation)
    self.didChange()
  }

  static func save(_ context: ModelContext, operation: String) throws(DDayStoreError) {
    do {
      try context.save()
    } catch {
      context.rollback()
      self.logFailure(operation, error)
      throw DDayStoreError.saveFailed
    }
  }

  static func logFailure(_ operation: String, _ error: any Error) {
    self.logger.error(
      "DDayStore \(operation, privacy: .public) failed: \(String(describing: type(of: error)), privacy: .public)"
    )
  }
}
