import Core
import DDayStoreInterface
import Foundation
import Observation

/// 홈 목록의 상태와 로직. 저장소에서 디데이와 폴더를 한 번 불러와 오늘 기준으로 정렬해 보여 주고, 칩으로 거르고, 스와이프로 지우고,
/// 편집 결과를 반영한다.
///
/// - 불러오기는 디데이(`fetchAll`) → 폴더(`fetchFolders`) 순서로 묶어 한 번이다. 둘 중 하나라도 실패하면 `.loadFailed` 이고
///   다시 불러오기는 둘 다 다시 읽는다 (한쪽만 보이는 반쪽 상태를 만들지 않는다).
///   실패하면 다시 시도 버튼·앱 복귀(`sceneBecameActive()`)·편집 저장(`dDaySaved(_:)`)으로 다시 불러온다.
///   한 번 `.loaded` 가 되면 이 모델의 수명 동안 `.loaded` 에서 벗어나지 않으므로 불러오기와 삭제는 겹치지 않는다.
/// - 편집 결과는 `dDaySaved`·`dDaySavedAsNew`·`dDayDeleted` 로 다시 읽지 않고 반영한다. 불러오는 중에 온 결과는 불러오기 결과 위에 적용한다.
///   불러오기 실패 중 저장 결과가 오면 다시 불러온다. 체크는 `timelineFilterSaved` 로만 바뀐다(편집 결과는 가진 체크를 둔다).
/// - "오늘"은 주입한 `today` 로 구하고, 앱 복귀·날짜 변경·시간대 변경 때 다시 구해 바뀌었을 때만 다시 정렬한다.
///   카드 나이도 이 오늘로 다시 구한다. 저장소는 다시 읽지 않는다.
/// - 삭제는 항목을 바로 숨긴 뒤 저장소에서 지운다. 실패하면 원래 자리로 돌려놓고 알림창을 띄운다.
///   성공(`.notFound` 포함)하면 `onDDayDeleted` 로 App 에 알린다 (App 이 떠 있는 달력에 넘기고 알림을 다시 예약한다). 편집 결과·폴더 관리로 온
///   `dDayDeleted(id:)` 는 알리지 않는다 (App 이 그 경로에서 이미 다시 예약한다).
/// - 필터·폴더 해석은 `rebuild()` 에서만 한다. 편집 결과로 폴더가 바뀐 디데이는 같은 차례에 필터 결과에서 빠지거나 들어온다.
///   [+] 는 지금 필터가 폴더면 그 폴더 id 를 넘긴다 (추가 모드 기본 폴더).
/// - 폴더 관리 결과: [폴더 관리](칩·툴바)는 목록이 있을 때만 App 에 알리고(`onFolderManagerTapped`), App 이 관리 화면에
///   `folders`·`folderDDayCounts` 를 넘긴다. 바뀐 폴더 목록은 `foldersChanged(_:)`, 함께 지운 디데이는 `dDayDeleted(id:)` 로
///   다시 읽지 않고 반영한다 (고른 칩 폴더가 지워지면 전체로).
/// - [달력으로 보기](툴바)는 목록이 있을 때만 App 에 알리고(`onCalendarTapped`), App 이 달력 화면에 `visibleDDays`·`folders` 를
///   넘긴다. 그 뒤 달력에 넘길 결과(편집·폴더·스와이프 삭제)는 App 이 이 모델과 같은 차례에 달력에도 넘긴다.
/// - [앱 정보](툴바)는 상태와 무관하게 App 에 알린다(`onInfoTapped`). App 이 앱 정보 시트(`AppInfoView`)를 띄운다.
/// - 알림 탭(App): `dDay(id:)` 로 불러온 목록에서 디데이를 찾고(필터 무관, 삭제 중·불러오기 전·실패면 nil),
///   `onLoadFinished` 로 불러오기가 끝날 때마다(성공 true·실패 false) 알린다. App 은 불러오는 중에 온 탭을 보류했다가
///   이 콜백에서 다시 판단한다. 콜백은 `content`·`folders` 와 불러오는 중에 온 편집 결과까지 반영한 뒤에 부른다.
@MainActor
@Observable
public final class HomeModel {
  public enum Content: Equatable {
    /// 처음 불러오는 중, 또는 다시 시도 중
    case loading
    /// 불러오기 실패(저장소 열기 실패 포함)
    case loadFailed
    /// 필터를 적용해 정렬한 목록. 빈 배열이면 빈 화면 (`hasDDays` 로 두 종류를 가른다).
    case loaded([HomeItem])
  }

  public private(set) var content: Content = .loading
  /// 폴더 목록 (fetchFolders 순서). 불러오기 성공 때만 채운다. App 이 상세·편집을 열 때 넘긴다.
  public private(set) var folders: [DDayFolder] = []
  public private(set) var filter: HomeFilter = .all
  /// 필터와 무관하게 보이는(삭제 중이 아닌) 디데이가 하나라도 있다. 빈 화면 두 종류(디데이 없음·필터 결과 없음)를 가른다.
  public private(set) var hasDDays = false
  public private(set) var isDeleteFailedAlertPresented = false

  /// fetchAll 순서(생성 시각 순). 정렬 입력.
  private var dDays: [DDay] = []
  /// 삭제 진행 중이라 숨긴 id.
  private var deletingIDs: Set<UUID> = []
  /// 불러오는 중에 온 편집 결과 (온 순서). 불러오기가 성공하면 그 결과에 적용하고, 끝나면(성공·실패) 비운다.
  private var pendingEdits: [PendingEdit] = []
  /// 마지막 정렬에 쓴 오늘.
  private var currentDay: CalendarDay?
  private var isLoading = false

  @ObservationIgnored private let store: any DDayStoreClient
  @ObservationIgnored private let today: @MainActor () -> CalendarDay
  /// [+]. 인자는 추가 모드의 기본 폴더 (필터가 폴더일 때 그 id, 아니면 nil).
  @ObservationIgnored private let onAddTapped: @MainActor (_ folderID: UUID?) -> Void
  /// 카드 탭. App 이 상세를 연다.
  @ObservationIgnored private let onDDaySelected: @MainActor (DDay) -> Void
  /// [폴더 관리]. App 이 관리 화면을 연다.
  @ObservationIgnored private let onFolderManagerTapped: @MainActor () -> Void
  /// [달력으로 보기]. App 이 달력 화면을 연다.
  @ObservationIgnored private let onCalendarTapped: @MainActor () -> Void
  /// [앱 정보]. App 이 앱 정보 시트를 연다.
  @ObservationIgnored private let onInfoTapped: @MainActor () -> Void
  /// 스와이프 삭제 성공(`.notFound` 포함). App 이 떠 있는 달력에 넘기고 알림을 다시 예약한다.
  @ObservationIgnored private let onDDayDeleted: @MainActor (UUID) -> Void
  /// `load()` 가 한 번 끝날 때마다 한 번 (성공 true, 실패 false). App 이 보류한 알림 탭을 다시 판단한다.
  @ObservationIgnored private let onLoadFinished: @MainActor (_ succeeded: Bool) -> Void

  public init(
    store: any DDayStoreClient,
    today: @escaping @MainActor () -> CalendarDay,
    onAddTapped: @escaping @MainActor (_ folderID: UUID?) -> Void,
    onDDaySelected: @escaping @MainActor (DDay) -> Void,
    onFolderManagerTapped: @escaping @MainActor () -> Void = {},
    onCalendarTapped: @escaping @MainActor () -> Void = {},
    onInfoTapped: @escaping @MainActor () -> Void = {},
    onDDayDeleted: @escaping @MainActor (UUID) -> Void = { _ in },
    onLoadFinished: @escaping @MainActor (_ succeeded: Bool) -> Void = { _ in }
  ) {
    self.store = store
    self.today = today
    self.onAddTapped = onAddTapped
    self.onDDaySelected = onDDaySelected
    self.onFolderManagerTapped = onFolderManagerTapped
    self.onCalendarTapped = onCalendarTapped
    self.onInfoTapped = onInfoTapped
    self.onDDayDeleted = onDDayDeleted
    self.onLoadFinished = onLoadFinished
  }

  // MARK: - Events

  /// 처음 나타날 때 불러온다. 불러오는 중이거나 이미 끝났으면(성공·실패) 아무것도 하지 않는다.
  public func onAppear() async {
    guard self.content == .loading, !self.isLoading else { return }
    await self.load()
  }

  /// 불러오기 실패 화면의 다시 시도.
  public func retryButtonTapped() async {
    await self.retryLoad()
  }

  /// 앱이 다시 활성화됨: 오늘을 다시 구하고, 불러오기에 실패한 상태면 한 번 다시 불러온다.
  public func sceneBecameActive() async {
    self.refreshToday()
    await self.retryLoad()
  }

  /// 날짜·시간대가 바뀜: 오늘을 다시 구한다 (다시 불러오지 않는다).
  public func calendarDayChanged() {
    self.refreshToday()
  }

  /// [+]: 지금 필터가 `.folder(id)` 면 id, 그 밖(전체·미분류·불러오기 전·실패)은 nil 을 넘긴다.
  public func addButtonTapped() {
    if case let .folder(id) = self.filter {
      self.onAddTapped(id)
    } else {
      self.onAddTapped(nil)
    }
  }

  /// 칩 탭. 목록이 있을 때만 받는다. 지금 폴더 목록에 없는 폴더면 무시한다.
  public func filterSelected(_ filter: HomeFilter) {
    guard case .loaded = self.content else { return }
    if case let .folder(id) = filter, !self.folders.contains(where: { $0.id == id }) {
      return
    }
    self.filter = filter
    self.rebuild()
  }

  /// [폴더 관리] (칩 줄 끝 칩·툴바 버튼). 목록이 있을 때만 App 에 알린다. 불러오는 중·실패면 무시한다.
  public func folderManagerButtonTapped() {
    guard case .loaded = self.content else { return }
    self.onFolderManagerTapped()
  }

  /// [달력으로 보기] (툴바). 목록이 있고 스와이프 삭제가 진행 중이 아닐 때만 App 에 알린다. 불러오는 중·실패·삭제 중이면 무시한다.
  /// 삭제 중에 열면 달력은 그 디데이를 뺀 목록으로 시작하는데, 삭제가 실패해 홈에 돌아와도 달력에는 알리지 않기 때문이다.
  public func calendarButtonTapped() {
    guard case .loaded = self.content, self.deletingIDs.isEmpty else { return }
    self.onCalendarTapped()
  }

  /// [앱 정보] (툴바). 불러오기 상태와 무관하게 App 에 알린다 (앱 약속·라이선스는 저장소와 상관없다).
  public func infoButtonTapped() {
    self.onInfoTapped()
  }

  /// 폴더 관리 결과로 폴더 목록이 바뀜 (추가·수정·순서·삭제). 다시 읽지 않고 같은 차례에 칩·필터·카드에 반영한다:
  /// 이름·색이 바뀐 폴더는 카드·칩에, 지운 폴더를 가리키던 디데이는 미분류로 보이고, 고른 칩 폴더가 지워지면 전체로.
  /// 목록이 없으면(불러오는 중·실패) 무시한다: 관리 화면은 `.loaded` 에서만 열리고 `.loaded` 는 벗어나지 않아
  /// 정상 흐름에서 오지 않는다 (오더라도 다음 불러오기가 저장소의 최신 폴더를 읽는다).
  public func foldersChanged(_ folders: [DDayFolder]) {
    guard case .loaded = self.content else { return }
    self.folders = folders
    self.rebuild()
  }

  /// 카드 탭: App 이 상세를 연다 (`onDDaySelected`). 보이는 항목만 선택한다 (삭제 중이거나 없는 id 는 무시).
  public func dDayTapped(id: UUID) {
    guard !self.deletingIDs.contains(id), let dDay = self.dDays.first(where: { $0.id == id }) else { return }
    self.onDDaySelected(dDay)
  }

  /// 스와이프 삭제. 같은 차례에 항목을 숨기고 저장소 삭제 Task 를 시작해 돌려준다.
  /// 성공(`.notFound` 포함)하면 `onDDayDeleted` 를 그 id 로 한 번 부르고, 실패하면 부르지 않는다.
  /// 목록이 없거나, 없는 id 거나, 이미 삭제 중이면 무시하고 nil.
  @discardableResult
  public func deleteSwiped(id: UUID) -> Task<Void, Never>? {
    guard case .loaded = self.content, self.dDays.contains(where: { $0.id == id }),
          !self.deletingIDs.contains(id)
    else {
      return nil
    }
    self.deletingIDs.insert(id)
    self.rebuild()
    return Task { await self.finishDelete(id: id) }
  }

  public func deleteFailedAlertDismissed() {
    self.isDeleteFailedAlertPresented = false
  }

  /// 편집 화면이 저장함 (추가·수정·새로 저장). 저장소를 다시 읽지 않고 반영한다.
  /// 불러오기 실패 상태면 저장소가 열린다는 뜻이라 다시 불러오기를 시작해 그 Task 를 돌려준다. 그 밖에는 nil.
  /// 삭제 중인 id 면 값만 바꾸고 계속 숨긴다 (삭제가 실패하면 바뀐 값으로 돌아온다). 이미 있는 id 면 체크는 가진 값을 둔다.
  @discardableResult
  public func dDaySaved(_ dDay: DDay) -> Task<Void, Never>? {
    switch self.content {
    case .loaded:
      self.dDays.upsert(dDay)
      self.rebuild()
      return nil
    case .loading:
      self.pendingEdits.append(.saved(dDay))
      return nil
    case .loadFailed:
      // 다시 읽은 결과에 저장된 값이 들어 있다. 겹친 다시 불러오기는 retryLoad 의 조건이 막는다.
      return Task { await self.retryLoad() }
    }
  }

  /// 편집 화면이 원래 디데이 대신 새로 저장함 (원래 id 는 저장소에 없다). 다시 읽지 않고 원래 항목을 빼고 새 항목을 넣는다.
  /// 불러오기 실패 상태면 다시 불러오기를 시작해 그 Task 를 돌려준다 (`dDaySaved` 와 같다). 그 밖에는 nil.
  /// 원래 id 가 삭제 중이어도 목록에서 빼므로 (`dDayDeleted` 와 같다) 홈 삭제가 실패해도 돌아오지 않는다.
  @discardableResult
  public func dDaySavedAsNew(_ dDay: DDay, replacing originalID: UUID) -> Task<Void, Never>? {
    switch self.content {
    case .loaded:
      self.dDays.removeAll { $0.id == originalID }
      self.dDays.upsert(dDay)
      self.rebuild()
      return nil
    case .loading:
      self.pendingEdits.append(.deleted(originalID))
      self.pendingEdits.append(.saved(dDay))
      return nil
    case .loadFailed:
      // 정상 흐름에선 오지 않는다 (수정은 .loaded 에서만 열린다). 다시 읽은 결과에 새 값이 들어 있다.
      return Task { await self.retryLoad() }
    }
  }

  /// 기념일 보기(상세 목록 체크) 저장 성공. 가진 디데이의 `timelineFilter` 만 바꾸고 다른 필드는 그대로 둔다: 체크 저장이
  /// 돌려준 DDay 의 제목·스케줄·폴더는 쓰기가 행을 읽은 순간 값이라, 편집 저장과 겹치면 낡았을 수 있다.
  /// 없는 id 는 무시한다(지운 디데이를 되살리지 않는다). 삭제 중인 id 면 값만 바꾼다(`dDaySaved` 와 같다).
  /// 불러오는 중이면 불러온 목록에 적용한다. 불러오기 실패 상태면 무시한다: 목록이 없고, 다음 불러오기가 저장된 체크를 읽는다.
  /// 정렬·필터·카드는 체크를 쓰지 않아 순서·화면은 그대로이고, 항목의 DDay 값만 맞추려고 다시 만든다.
  public func timelineFilterSaved(id: UUID, filter: DDayTimelineFilter) {
    switch self.content {
    case .loaded:
      guard self.dDays.setTimelineFilter(filter, id: id) else { return }
      self.rebuild()
    case .loading:
      self.pendingEdits.append(.timelineFilterSaved(id, filter))
    case .loadFailed:
      break
    }
  }

  /// 편집 화면이 지움. 저장소를 다시 읽지 않고 반영한다. 없는 id 는 무시한다.
  /// 불러오기 실패 상태면 목록이 없으므로 무시한다. 삭제 중인 id 면 목록에서만 빼서, 홈 삭제가 실패해도 돌아오지 않는다.
  public func dDayDeleted(id: UUID) {
    switch self.content {
    case .loaded:
      guard self.dDays.contains(where: { $0.id == id }) else { return }
      self.dDays.removeAll { $0.id == id }
      self.rebuild()
    case .loading:
      self.pendingEdits.append(.deleted(id))
    case .loadFailed:
      break
    }
  }

  // MARK: - Private

  /// 끝날 때(성공·실패) 상태를 다 정한 뒤 `onLoadFinished` 를 한 번 부른다.
  private func load() async {
    self.isLoading = true
    let succeeded: Bool
    do {
      // 순서 고정: 디데이 먼저. 디데이 읽기가 실패하면 폴더는 읽지 않는다.
      var dDays = try await self.store.fetchAll()
      let folders = try await self.store.fetchFolders()
      for edit in self.pendingEdits {
        switch edit {
        case let .saved(dDay): dDays.upsert(dDay)
        case let .timelineFilterSaved(id, filter): dDays.setTimelineFilter(filter, id: id)
        case let .deleted(id): dDays.removeAll { $0.id == id }
        }
      }
      self.folders = folders
      self.dDays = dDays
      self.currentDay = self.today()
      self.rebuild()
      succeeded = true
    } catch {
      // folders·dDays 는 건드리지 않는다 (`.loaded` 뒤에는 다시 불러오지 않으므로 처음이면 비어 있다).
      self.content = .loadFailed
      succeeded = false
    }
    self.isLoading = false
    self.pendingEdits = []
    // 콜백 안에서 `content`·`dDay(id:)`·`folders` 가 새 값이도록 마지막에 부른다.
    self.onLoadFinished(succeeded)
  }

  private func retryLoad() async {
    guard self.content == .loadFailed, !self.isLoading else { return }
    self.content = .loading
    await self.load()
  }

  private func refreshToday() {
    let day = self.today()
    guard day != self.currentDay else { return }
    self.currentDay = day
    if case .loaded = self.content {
      self.rebuild()
    }
  }

  private func finishDelete(id: UUID) async {
    do {
      try await self.store.delete(id: id)
      self.removeDeleted(id: id)
      self.onDDayDeleted(id)
    } catch DDayStoreError.notFound {
      // 이미 없는 것은 원하는 결과다.
      self.removeDeleted(id: id)
      self.onDDayDeleted(id)
    } catch {
      self.deletingIDs.remove(id)
      self.rebuild()
      self.isDeleteFailedAlertPresented = true
    }
  }

  /// 이미 숨긴 항목이라 화면은 바뀌지 않는다.
  private func removeDeleted(id: UUID) {
    self.dDays.removeAll { $0.id == id }
    self.deletingIDs.remove(id)
  }

  /// `content` 의 목록·`hasDDays` 는 여기서만 만든다. 필터와 폴더 해석도 여기서만 한다.
  /// dDays 순서가 그대로라 삭제 실패로 돌아온 항목은 원래 자리에 놓인다.
  private func rebuild() {
    guard let day = self.currentDay else { return }
    // 고른 폴더가 목록에서 사라지면(폴더 관리에서 지운 폴더) 전체로.
    if case let .folder(id) = self.filter, !self.folders.contains(where: { $0.id == id }) {
      self.filter = .all
    }
    let folderByID = Dictionary(self.folders.map { ($0.id, $0) }) { first, _ in first }
    let visible = self.dDays.filter { !self.deletingIDs.contains($0.id) }
    self.hasDDays = !visible.isEmpty
    let filter = self.filter
    let filtered = visible.filter { dDay in
      switch filter {
      case .all: true
      case let .folder(id): dDay.folderID == id
      case .unfiled: dDay.folderID.flatMap { folderByID[$0] } == nil
      }
    }
    self.content = .loaded(
      DDayListOrder.entries(filtered, today: day, schedule: \.schedule).map { entry in
        HomeItem(entry: entry, folder: entry.item.folderID.flatMap { folderByID[$0] }, today: day)
      }
    )
  }
}

// MARK: - App 이 읽는 값

public extension HomeModel {
  /// 불러온 목록에서 그 id 의 디데이 (칩 필터와 무관). 목록이 없거나, 없는 id 거나, 삭제 중이면 nil. App 이 알림 탭 id 를 찾을 때 쓴다.
  func dDay(id: UUID) -> DDay? {
    guard case .loaded = self.content, !self.deletingIDs.contains(id) else { return nil }
    return self.dDays.first { $0.id == id }
  }

  /// 불러온 디데이 중 삭제 중이 아닌 것 (fetchAll 순서, 칩 필터와 무관). 목록이 없으면(불러오는 중·실패) [].
  /// App 이 달력을 열 때 넘긴다 (`dDay(id:)` 와 같은 기준).
  var visibleDDays: [DDay] {
    guard case .loaded = self.content else { return [] }
    return self.dDays.filter { !self.deletingIDs.contains($0.id) }
  }

  /// 폴더 id → 안의 디데이 수. 삭제 중이 아닌 디데이 중 지금 `folders` 에 있는 폴더를 가리키는 것만 센다
  /// (없는 폴더를 가리키는 디데이는 미분류라 세지 않는다). App 이 관리 화면을 열 때 넘긴다.
  var folderDDayCounts: [UUID: Int] {
    let folderIDs = Set(self.folders.map(\.id))
    var counts: [UUID: Int] = [:]
    for dDay in self.dDays where !self.deletingIDs.contains(dDay.id) {
      guard let folderID = dDay.folderID, folderIDs.contains(folderID) else { continue }
      counts[folderID, default: 0] += 1
    }
    return counts
  }
}

/// 불러오는 중에 온 편집 결과.
private enum PendingEdit {
  case saved(DDay)
  case deleted(UUID)
  case timelineFilterSaved(UUID, DDayTimelineFilter)
}
