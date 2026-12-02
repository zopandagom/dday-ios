import Core
import DDayStoreInterface
import Foundation
import HomeFeature
import Observation

/// Example 의 화면 흐름(홈 → 상세 push → 흉내 편집). App 의 `AppFlow` 와 같은 규칙으로 홈·상세 모델을 잇는다.
/// 시나리오 하나마다 하나를 만들고 `ExampleSession` 이 들고 있다.
///
/// - [앱 정보] 는 앱 정보 시트를 연다 (App 과 같다).
/// - 카드 탭은 상세를 연다. 상세가 떠 있는 동안 다시 열지 않는다 (두 번 탭·push 중 탭).
/// - 상세는 열 때 홈의 폴더 목록을 넘긴다 (App 과 같다).
/// - 상세 [편집] 은 편집 화면 대신 흉내 확인창(`editingDDay`)을 띄운다. 고른 동작을 저장소에 실제로 하고,
///   성공하면 결과를 홈·상세 둘 다에 넘긴다 (실패하면 넘기지 않는다). 상세가 지워졌으면(`isRemoved`) 상세를 닫는다.
/// - "3초 뒤 …" 동작은 그 사이 [기념일] 목록 화면을 띄워 두고, 목록 화면 위에서 결과가 반영되는 것을 본다
///   (App 의 "끌어내려 닫은 뒤 늦게 끝난 옛 편집" 과 같은 모양).
/// - "3초 뒤 다른 디데이로 바꾸기" 는 App 의 알림 탭 전환처럼 새 세션 id 로 상세를 다른 디데이 모델로 바꾼다
///   (목적지 View 에 `.id(session.id)` 를 붙이는 것도 App 과 같다). 기념일 목록 목적지도 App 과 같이 `.id` 바깥에 붙인다
///   (`presentedTimeline`·`timelineDismissed(detailSessionID:)`): 바뀌면 새 모델이 false 라 목록이 빠진다.
@MainActor
@Observable
final class ExampleFlow {
  /// 떠 있는 상세 하나. `==`·`hash` 는 세션 id 만 본다 (디데이 id 가 바뀌어도 다시 push 하지 않는다).
  struct DetailSession: Identifiable, Hashable {
    let id: UUID
    let model: DDayDetailModel

    static func == (lhs: Self, rhs: Self) -> Bool {
      lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
      hasher.combine(self.id)
    }
  }

  let homeModel: HomeModel
  private(set) var detail: DetailSession?
  /// 흉내 편집 확인창이 떠 있는 디데이 (상세 [편집] 을 누른 때의 값).
  private(set) var editingDDay: DDay?
  /// 앱 정보 시트가 떠 있음.
  private(set) var isInfoPresented = false

  @ObservationIgnored private let store: any DDayStoreClient
  @ObservationIgnored private let today: @MainActor () -> CalendarDay
  /// "사진 바꿔 저장" 이 고를 다음 색 순서.
  @ObservationIgnored private var nextPhotoColorIndex = 0

  init(store: any DDayStoreClient, today: @escaping @MainActor () -> CalendarDay) {
    // 홈 콜백이 self 를 강하게 잡지 않도록 약한 참조 상자를 넘기고 init 끝에서 채운다.
    let flowReference = WeakExampleFlowReference()
    self.store = store
    self.today = today
    self.homeModel = HomeModel(
      store: store,
      today: today,
      // Example 에는 추가 화면이 없다 (기본 폴더 id 는 DDayEditor Example 에서 확인한다).
      onAddTapped: { _ in },
      onDDaySelected: { flowReference.flow?.openDetail($0) },
      onInfoTapped: { flowReference.flow?.infoTapped() }
    )
    flowReference.flow = self
  }

  /// [앱 정보]: 앱 정보 시트를 연다.
  private func infoTapped() {
    self.isInfoPresented = true
  }

  /// 상세 바인딩의 set(nil): 뒤로 가기·스와이프로 닫힘. 이미 닫혔으면 아무것도 하지 않는다.
  func detailDismissed() {
    guard self.detail != nil else { return }
    self.detail = nil
    self.editingDDay = nil
  }

  /// 기념일 목록 목적지의 item (App 의 `AppFlow.presentedTimeline` 과 같다): 떠 있는 상세 세션이 목록을 띄웠으면 그 세션,
  /// 아니면 nil. 상세가 닫히거나(nil) 새 세션으로 바뀌면(새 모델은 false) 같은 차례에 nil 이 되어 목록이 빠진다.
  var presentedTimeline: DetailSession? {
    guard let detail = self.detail, detail.model.isTimelinePresented else { return nil }
    return detail
  }

  /// 기념일 목록 바인딩의 set(nil): 뒤로 가기·스와이프. 그 목록을 띄운 세션이 지금 세션일 때만 모델에 넘긴다.
  /// 실제로 걸러지는 것은 상세가 이미 닫혀(`detail == nil`) 넘길 모델이 없는 경우뿐이다. 다른 디데이로 바꾼 뒤 늦게 온 옛 목록의
  /// set(nil) 은 거르지 않아도 새 모델이 이미 false 라 무해하다.
  func timelineDismissed(detailSessionID: UUID) {
    guard let detail = self.detail, detail.id == detailSessionID else { return }
    detail.model.timelineDismissed()
  }

  /// 앱 정보 시트 바인딩의 set(false).
  func infoDismissed() {
    self.isInfoPresented = false
  }

  /// 흉내 확인창이 닫힘 (취소·바깥 탭, 또는 동작 버튼 뒤).
  /// 동작 버튼은 확인창이 넘긴 디데이를 인자로 받으므로, 이 호출이 버튼 동작보다 먼저 와도 결과가 같다.
  func editDialogDismissed() {
    self.editingDDay = nil
  }

  /// "사진 바꿔 저장": 다음 색의 새 사진으로 바꾼다 (저장소가 새 사진 id 를 만든다).
  @discardableResult
  func replacePhotoTapped(_ dDay: DDay) -> Task<Void, Never> {
    let colors = Self.replacementColors[self.nextPhotoColorIndex % Self.replacementColors.count]
    self.nextPhotoColorIndex += 1
    let cardPhoto = ExamplePhotos.cardPhoto(colors.0, colors.1)
    return self.save(dDay) { $0.photo = .replace(cardPhoto) }
  }

  /// "사진 지워 저장".
  @discardableResult
  func removePhotoTapped(_ dDay: DDay) -> Task<Void, Never> {
    self.save(dDay) { $0.photo = .remove }
  }

  /// "폴더 바꿔 저장": 홈 폴더 목록에서 다음 폴더로 바꾼다 (마지막 폴더 → 미분류 → 첫 폴더 순환). 폴더가 없으면 미분류 그대로.
  @discardableResult
  func changeFolderTapped(_ dDay: DDay) -> Task<Void, Never> {
    let ids: [UUID?] = self.homeModel.folders.map(\.id) + [nil]
    let next: UUID? = if let index = ids.firstIndex(of: dDay.folderID) {
      ids[(index + 1) % ids.count]
    } else {
      ids.first ?? nil
    }
    return self.save(dDay) { $0.folderID = next }
  }

  /// "제목 바꿔 저장": 사진은 그대로 두고 제목 끝에 "*" 를 붙인다.
  @discardableResult
  func renameTapped(_ dDay: DDay) -> Task<Void, Never> {
    self.save(dDay) { $0.title += "*" }
  }

  /// "날짜 바꿔 저장": D+ 방식, 오늘 − 30일 시작으로 바꾼다 (기념일 목록이 새 날짜 기준으로 바뀌는지 확인).
  /// 이미 그 스케줄이면 오늘 − 60일로 바꿔, 누를 때마다 스케줄이 실제로 바뀐다 (같은 스케줄이면 다시 스크롤하지 않는다).
  @discardableResult
  func changeDateTapped(_ dDay: DDay) -> Task<Void, Never> {
    let today = self.today()
    let thirtyDaysAgo = DDaySchedule(date: .solar(today.adding(days: -30) ?? today), countingStyle: .dPlus)
    let schedule = dDay.schedule == thirtyDaysAgo
      ? DDaySchedule(date: .solar(today.adding(days: -60) ?? today), countingStyle: .dPlus)
      : thirtyDaysAgo
    return self.save(dDay) { $0.schedule = schedule }
  }

  /// "3초 뒤 …": 확인창을 닫고 3초 뒤 `action` 을 부른다 (그 사이 [기념일] 목록 화면을 띄워 둔다).
  func delayed(_ action: @escaping @MainActor () -> Void) {
    self.editingDDay = nil
    Task { @MainActor in
      try? await Task.sleep(for: .seconds(3))
      action()
    }
  }

  /// "다른 디데이로 바꾸기": 홈 목록에서 지금 디데이가 아닌 첫 디데이로 상세를 바꾼다 (새 세션 id, App 의 알림 탭 전환과 같다).
  /// 상세가 없거나 다른 디데이가 없으면 아무것도 하지 않는다.
  func switchDetailTapped() {
    guard let current = self.detail?.model.dDay.id,
          case let .loaded(items) = self.homeModel.content,
          let other = items.first(where: { $0.dDay.id != current })?.dDay
    else { return }
    self.editingDDay = nil
    self.detail = DetailSession(id: UUID(), model: self.makeDetailModel(other))
  }

  /// "하루 뒤로": Example 시계를 하루 미루고 홈·상세에 날짜 변경을 넘긴다 (재정렬·상세 오늘 변경 수동 확인용).
  func advanceOneDayTapped(clock: ExampleClock) {
    clock.advanceOneDay()
    self.homeModel.calendarDayChanged()
    self.detail?.model.calendarDayChanged()
  }

  /// "삭제": 저장소에서 지운다. 이미 지워졌으면(`.notFound`) 편집 화면처럼 지워진 것으로 넘긴다.
  @discardableResult
  func deleteTapped(_ dDay: DDay) -> Task<Void, Never> {
    self.editingDDay = nil
    return Task { [weak self, store] in
      do throws(DDayStoreError) {
        try await store.delete(id: dDay.id)
      } catch {
        // 이미 지워짐(`.notFound`)은 지워진 것으로 넘기고, 그 밖의 실패는 결과를 넘기지 않는다.
        guard error == .notFound else { return }
      }
      self?.dDayDeleted(id: dDay.id)
    }
  }

  // MARK: - Private

  private static let replacementColors: [(ExamplePhotos.RGB, ExamplePhotos.RGB)] = [
    (.init(0.55, 0.75, 1), .init(0.8, 0.6, 1)),
    (.init(1, 0.6, 0.5), .init(1, 0.85, 0.4)),
    (.init(0.5, 0.85, 0.6), .init(0.4, 0.7, 0.9)),
  ]

  private func openDetail(_ dDay: DDay) {
    guard self.detail == nil else { return }
    self.detail = DetailSession(id: UUID(), model: self.makeDetailModel(dDay))
  }

  private func makeDetailModel(_ dDay: DDay) -> DDayDetailModel {
    DDayDetailModel(
      dDay: dDay,
      folders: self.homeModel.folders,
      store: self.store,
      today: self.today,
      onEditTapped: { [weak self] in self?.editingDDay = $0 },
      // 기념일 보기 저장 성공: 다음에 같은 카드를 열 때 홈이 가진 값으로 상세를 만들므로 홈에 체크만 반영한다 (App 과 같다).
      onTimelineFilterSaved: { [weak self] in
        self?.homeModel.timelineFilterSaved(id: $0.id, filter: $0.timelineFilter)
      }
    )
  }

  /// 확인창에 띄운 디데이(`dDay`)를 `change` 로 고친 내용으로 저장하고, 성공하면 결과를 넘긴다.
  private func save(_ dDay: DDay, _ change: (inout DDayDraft) -> Void) -> Task<Void, Never> {
    self.editingDDay = nil
    var draft = dDay.draft
    change(&draft)
    return Task { [weak self, store, draft] in
      guard let saved = try? await store.update(id: dDay.id, draft) else { return }
      self?.dDaySaved(saved)
    }
  }

  private func dDaySaved(_ dDay: DDay) {
    self.homeModel.dDaySaved(dDay)
    self.detail?.model.dDaySaved(dDay)
  }

  private func dDayDeleted(id: UUID) {
    self.homeModel.dDayDeleted(id: id)
    self.detail?.model.dDayDeleted(id: id)
    if self.detail?.model.isRemoved == true {
      self.detail = nil
    }
  }
}

/// `ExampleFlow` 를 약하게 가리키는 상자. 홈 콜백이 init 중에 만들어지므로 self 대신 이것을 잡는다.
@MainActor
private final class WeakExampleFlowReference {
  weak var flow: ExampleFlow?
}
