import Core
import DDayStoreInterface
import Foundation
import Observation

/// 디데이 상세 화면의 상태와 로직. App(또는 Example)이 홈 카드 탭·달력 항목 탭·알림 탭에서 만들어 소유하고(알림 탭으로 다른
/// 디데이를 열면 새 모델로 바꾼다), 편집 결과를 홈·이 모델(달력이 떠 있으면 달력에도)에 넘긴다.
///
/// - 폴더: 열 때 App 이 홈의 폴더 목록(`HomeModel.folders`)을 넘기고, 지금 디데이의 폴더(`folder`)는 그 목록에서 찾는다.
///   편집 결과로 `dDay` 가 바뀌거나 폴더 관리 결과로 목록이 바뀌면(`foldersChanged`) 같은 차례에 따라 바뀐다
///   (따로 상태를 두지 않는다). 함께 지운 디데이는 `dDayDeleted(id:)` 로 와서 `isRemoved` 가 된다.
/// - 사진의 압축본은 나타날 때 `fetchPhoto(id:)` 로 한 번 읽는다. 실패(`.failed`)한 읽기만 앱 복귀 때 한 번 다시 읽는다.
///   읽는 중·nil·실패면 화면은 썸네일을 보인다. 압축본 디코딩은 View 가 한다 (Model 은 `Data` 만 둔다).
/// - "오늘"은 주입한 `today` 로 구하고, 앱 복귀·날짜 변경·시간대 변경 때 다시 구해 바뀌었을 때만 카운트·나이·기념일 목록을
///   다시 계산한다 (기념일 목록은 이미 덮은 끝을 줄이지 않는다).
/// - 기념일 목록(`timeline`): Core `DDayTimeline` 으로 목록 첫 날(디데이 날짜와 오늘 중 이른 날)부터 오늘 + 10년까지 만들고,
///   아래쪽 행이 나타나면(`timelineRowAppeared`) 다음 10년 묶음을 덧붙인다. 모두 동기 계산이라 로딩·실패 상태가 없다.
///   편집 저장으로 스케줄이 바뀔 때·체크 변경·저장 실패 되돌림·새로 저장으로 기념일 보기가 바뀔 때만 처음 범위로 다시
///   만든다 (제목·폴더·사진만 바뀌면 그대로).
///   상세의 [기념일] 행에서 push 하는 목록 화면(`isTimelinePresented`, `timelineRowTapped`·`timelineDismissed`)이 그린다.
///   목록 목적지는 App·Example 이 상세 목적지 내용의 `.id` 바깥에 `navigationDestination(item:)` 로 붙인다
///   (세션이 바뀌면 새 모델이 false 라 목록이 빠진다).
///   스케줄이 바뀐 저장·체크 변경·저장 실패 되돌림·새로 저장으로 기념일 보기가 바뀔 때마다 `timelineScrollGeneration` 이
///   늘어 목록 화면이 오늘 행으로 다시
///   스크롤한다.
/// - 기념일 보기(`timelineFilter`): 목록 화면의 [100일 단위]·[연 단위] 체크. 누르는 차례에 값·목록이 바뀌고(저장을 기다리지
///   않음, 처음 범위로 다시 만들고 오늘 행으로 다시 스크롤) 저장소에는 `updateTimelineFilter` 로 한 번에 하나씩 쓴다.
///   쓰는 동안 누른 것은 끝난 뒤 마지막 값으로 한 번 더 쓴다(저장소 Impl 은 호출마다 따로 돌아 끝나는 순서를 보장하지 않는다).
///   실패하면 마지막으로 저장된 값으로 되돌리고, 목록 화면이 떠 있으면 알림창을 켠다(그동안 저장된 값으로 되돌려 눌렀으면
///   되돌릴 것이 없어 아무것도 하지 않는다). 성공한 결과는 `onTimelineFilterSaved`
///   로 App 에 넘기고, App 은 그 id·체크만 홈·달력의 디데이 값에 반영한다(다음에 상세를 열 때 쓰는 값. 결과의 다른 필드는
///   쓰기가 행을 읽은 순간 값이라 겹친 편집 저장보다 낡았을 수 있다). 지워진 뒤·새로 저장으로 id 가 바뀐 뒤 온 결과는 버린다.
/// - 편집 결과: 같은 디데이의 저장은 내용을 바꾸고 사진 id 가 바뀌면 압축본을 다시 읽는다. 원래 id 를 대신한 새로 저장은
///   새 디데이로 바꾼다. 지금 보는 디데이가 지워지면 `isRemoved` 가 되고 App 이 상세를 닫는다.
/// - 공유: 툴바 [공유] 가 모델 상태(`isSharePresented`)로 iOS 공유 시트를 띄운다 (`DDayDetailModel+Share.swift` 머리 주석).
///
/// 불변식:
/// - I1: `largePhoto == nil` ⇔ `dDay.photo == nil`. `largePhoto` 는 **지금** `dDay.photo` 의 상태다 (사진 id 가 바뀌는
///   같은 차례에 바꾼다). 예외: 편집 저장과 압축본 읽기가 저장소에서 겹치면, 옛 사진 id 로 시작한 읽기가 저장 뒤 상태를 읽어
///   새 사진의 Data(또는 짝 불일치 nil → `.unavailable`)를 받을 수 있다. 저장소가 압축본과 함께 사진 id 를 돌려주지 않아
///   가려낼 수 없다. 이 어긋남은 곧 오는 `dDaySaved`(같은 저장의 결과)가 키를 바꿔 다시 읽을 때까지만이다.
/// - I2: 읽기 결과는 시작할 때의 키(디데이 id·사진 id)가 지금 키와 같고 지워지지 않았을 때만 반영한다. 취소 대신 키로 거른다
///   (저장소는 취소를 보지 않는다).
/// - I3: 한 키에 동시에 도는 읽기는 하나다 (`onAppear` 는 `.notLoaded`, `sceneBecameActive` 는 `.failed` 일 때만,
///   저장 결과는 키가 바뀔 때만 읽기를 시작한다).
/// - I4: `isRemoved` 가 true 면 모든 이벤트가 아무것도 하지 않는다. `dDay`·`largePhoto` 는 마지막 값 그대로다
///   (닫히는 애니메이션 동안 화면이 바뀌지 않게). `timeline`·`timelineScrollGeneration` 도 마지막 값 그대로다.
///   예외: `timelineDismissed()` 는 지워진 뒤에도 `isTimelinePresented` 를 끈다. 목록 화면이 이미 내려갔다는 사실을 받는
///   것이라, 무시하면 바인딩 get 이 계속 true 라 SwiftUI 가 목록을 다시 push 하거나 스택과 상태가 어긋난다
///   (지워졌는데 App 이 상세를 닫지 못한 경우의 대비). 다른 값은 바꾸지 않으므로 닫히는 동안 화면은 그대로다.
///   `timelineDismissed()`·`timelineFilterSaveFailedAlertDismissed()` 가 저장 실패 알림창을 끄는 것도 같은 이유의 예외다.
/// - I5: `timeline` 은 지금 `dDay.schedule`·`currentDay`·`timelineFilter` 로 만든 `DDayTimeline` 이다: `timeline == nil` ⇔
///   디데이 날짜를 구할 수 없음(`DDayCalculator.originalDay == nil`), `timeline?.schedule == dDay.schedule`,
///   `timeline?.today == currentDay`, `timeline?.filter == timelineFilter`.
/// - I6: `isTimelinePresented` ⇒ `timeline != nil`. 저장으로 timeline 이 nil 이 되면 같은 차례에 목록 화면을 닫는다
///   (지워진 뒤에는 timeline 이 바뀌지 않으므로 그대로 유지된다).
/// - I7: `savedTimelineFilter` 는 지금 `dDay.id` 의 저장소에 있다고 아는 값이다. `timelineFilter != savedTimelineFilter` 이고
///   지워지지 않았으면 쓰기 루프가 돌고 있다. 루프는 한 모델에 하나다(`isSavingTimelineFilter`).
/// - I8: `dDay.timelineFilter` 는 init·`dDaySavedAsNew` 에서만 읽는다. `dDaySaved`(편집 결과)는 필터를 바꾸지 않는다
///   (편집은 필터를 쓰지 않아 그 값은 같거나 낡았다). 성공한 필터 쓰기 결과로 `dDay` 를 바꾸지 않는다
///   (겹친 편집 결과보다 낡은 제목일 수 있다. 같은 이유로 App 도 홈·달력에 체크만 넘기고,
///   홈·달력의 `dDaySaved` 는 반대로 가진 체크를 둔다).
///   그래서 `dDay.timelineFilter` 는 화면의 값과 다를 수 있다.
/// - I9: `isSharePresented` 는 켤 때 지워지지 않았고 `shareURL != nil` 이었다. 끄기와 `onShareDismissed`(켠 회차마다 한 번)는
///   지워진 뒤에도 받는다 (I4 예외: 화면이 이미 내린 사실이고, App 의 보류 처리가 막히지 않게).
@MainActor
@Observable
public final class DDayDetailModel {
  /// 지금 사진(`dDay.photo`)의 압축본 상태. 사진이 없으면 `largePhoto` 는 nil.
  public enum LargePhoto: Equatable, Sendable {
    /// 아직 읽지 않음 (썸네일 표시)
    case notLoaded
    /// 읽는 중 (썸네일)
    case loading
    /// 압축본 JPEG (View 가 디코딩, 그 전·실패는 썸네일)
    case loaded(Data)
    /// `fetchPhoto` 가 nil (압축본 행 없음·짝 불일치) → 썸네일, 다시 읽지 않음
    case unavailable
    /// `fetchPhoto` 가 던짐 → 썸네일, 앱 복귀 때 한 번 다시 읽음
    case failed
  }

  /// 읽기 결과를 거르는 키. 디데이 id 나 사진 id 가 바뀌면 옛 결과는 버린다.
  private struct PhotoKey: Equatable {
    let dDayID: UUID
    let photoID: UUID
  }

  public private(set) var dDay: DDay
  public private(set) var status: DDayStatus
  public private(set) var largePhoto: LargePhoto?
  /// 지금 보는 디데이가 지워짐(편집 화면 삭제·이미 지워짐). 한 번 true 면 그대로. App 이 보고 상세를 닫는다.
  public private(set) var isRemoved = false
  /// 열 때 받은 폴더 목록 (폴더 관리 결과로 `foldersChanged` 가 바꾼다).
  public private(set) var folders: [DDayFolder]
  /// 기념일 목록. 날짜를 구할 수 없으면 nil (상세는 [기념일] 행을 숨긴다).
  public private(set) var timeline: DDayTimeline?
  /// 기념일 목록 화면이 떠 있음 (상세 위 push). `timelineRowTapped()` 가 켜고, 목적지 바인딩 set(nil)(뒤로 가기·스와이프,
  /// App·Example 이 넘긴다)의 `timelineDismissed()` 가 끈다. 날짜를 구할 수 없게 되면(timeline nil) 같은 차례에 끈다 (I6).
  public private(set) var isTimelinePresented = false
  /// 목록 화면이 오늘 행으로 다시 스크롤할 신호. 저장(saved·savedAsNew)으로 `dDay.schedule` 이 바뀔 때, 기념일 보기가
  /// 바뀔 때(칩·실패 되돌림·새로 저장) 1 씩 는다. 오늘 변경·제목·폴더·사진만 바뀐 저장으로는 그대로다. 값 자체에 뜻은 없고 바뀜만 본다 (View `.task(id:)`).
  public private(set) var timelineScrollGeneration = 0
  /// 기념일 목록에 보일 종류 (화면의 체크 칩). 누르는 차례에 바뀌고(저장을 기다리지 않음) `timeline` 도 같은 차례에 다시
  /// 만든다. 저장에 실패하면 마지막으로 저장된 값으로 돌아간다. 처음 값은 `dDay.timelineFilter`.
  public private(set) var timelineFilter: DDayTimelineFilter
  /// 기념일 보기 저장 실패 알림창 (목록 화면이 띄운다). 목록 화면이 떠 있을 때 실패하면 켜지고(그동안 저장된 값으로 되돌려
  /// 눌렀으면 되돌림·다시 스크롤·알림창 없음), 알림창을 닫거나
  /// 목록 화면이 내려가거나(`timelineDismissed`) 다시 열 때(`timelineRowTapped`) 꺼진다.
  public private(set) var isTimelineFilterSaveFailedAlertPresented = false
  /// 공유 시트가 떠 있음 (I9). App 은 true 인 동안 받은 공유 링크를 보류하고 알림 탭을 무시한다.
  public private(set) var isSharePresented = false

  /// 목록 화면이 들어갈 때·`timelineScrollGeneration` 이 바뀔 때 스크롤할 행 id (오늘). 목록이 없으면 nil.
  public var timelineScrollTarget: CalendarDay? {
    self.timeline?.today
  }

  /// 지금 디데이의 폴더. 없거나 목록에 없으면 nil (미분류).
  public var folder: DDayFolder? {
    self.dDay.folderID.flatMap { id in self.folders.first { $0.id == id } }
  }

  /// 나이 표시를 켰고 구할 수 있을 때 오늘(`currentDay`) 기준 나이. 그 밖은 nil. 홈 카드(`HomeItem.age`)와 같은 계산이다.
  public var age: DDayAge? {
    self.dDay.showsAge ? DDayAge(birthDate: self.dDay.schedule.date, today: self.currentDay) : nil
  }

  /// 마지막 카운트·나이 계산에 쓴 오늘.
  private var currentDay: CalendarDay

  @ObservationIgnored private let store: any DDayStoreClient
  @ObservationIgnored private let today: @MainActor () -> CalendarDay
  @ObservationIgnored private let onEditTapped: @MainActor (DDay) -> Void
  /// 체크 쓰기 성공 결과. id·`timelineFilter` 만 믿을 수 있다 (다른 필드는 겹친 편집 저장보다 낡았을 수 있다).
  @ObservationIgnored private let onTimelineFilterSaved: @MainActor (DDay) -> Void
  /// 저장소에 있다고 아는 기념일 보기 (I7).
  @ObservationIgnored private var savedTimelineFilter: DDayTimelineFilter
  /// 기념일 보기 쓰기 루프가 도는 중.
  @ObservationIgnored private var isSavingTimelineFilter = false
  @ObservationIgnored private let onShareDismissed: @MainActor () -> Void
  /// 띄운 회차의 `shareSheetDidDisappear()` 를 아직 받지 않음 (I9).
  @ObservationIgnored private var isShareDisappearPending = false

  public init(
    dDay: DDay,
    folders: [DDayFolder] = [],
    store: any DDayStoreClient,
    today: @escaping @MainActor () -> CalendarDay,
    onEditTapped: @escaping @MainActor (DDay) -> Void,
    onTimelineFilterSaved: @escaping @MainActor (DDay) -> Void = { _ in },
    onShareDismissed: @escaping @MainActor () -> Void = {}
  ) {
    let day = today()
    self.dDay = dDay
    self.folders = folders
    self.currentDay = day
    self.status = DDayStatus(schedule: dDay.schedule, today: day)
    self.timelineFilter = dDay.timelineFilter
    self.savedTimelineFilter = dDay.timelineFilter
    self.timeline = DDayTimeline(schedule: dDay.schedule, today: day, filter: dDay.timelineFilter)
    self.largePhoto = dDay.photo == nil ? nil : .notLoaded
    self.store = store
    self.today = today
    self.onEditTapped = onEditTapped
    self.onTimelineFilterSaved = onTimelineFilterSaved
    self.onShareDismissed = onShareDismissed
  }

  private var currentKey: PhotoKey? {
    self.dDay.photo.map { PhotoKey(dDayID: self.dDay.id, photoID: $0.id) }
  }

  // MARK: - Events

  /// 처음 나타날 때 압축본을 읽는다. 아직 읽지 않았을 때만 같은 차례에 `.loading` 으로 바꾸고 읽기 Task 를 돌려준다. 그 밖에는 nil.
  @discardableResult
  public func onAppear() -> Task<Void, Never>? {
    guard !self.isRemoved, self.largePhoto == .notLoaded else { return nil }
    return self.startLoading()
  }

  /// 앱이 다시 활성화됨: 오늘을 다시 구하고, 압축본 읽기에 실패한 상태면 한 번 다시 읽어 그 Task 를 돌려준다. 그 밖에는 nil.
  @discardableResult
  public func sceneBecameActive() -> Task<Void, Never>? {
    guard !self.isRemoved else { return nil }
    self.refreshToday()
    guard self.largePhoto == .failed else { return nil }
    return self.startLoading()
  }

  /// 날짜·시간대가 바뀜: 오늘을 다시 구한다 (저장소는 읽지 않는다).
  public func calendarDayChanged() {
    guard !self.isRemoved else { return }
    self.refreshToday()
  }

  /// 기념일 목록의 행이 화면에 나타남. 마지막 몇 행(`DDayTimeline.prefetchDistance`) 안이면 다음 10년 묶음을 덧붙인다.
  /// 같은 차례에 끝나므로 같은 행으로 다시 불려도 덧붙인 뒤의 목록으로 판단해 한 번만 덧붙는다. 지워진 뒤면 무시한다.
  public func timelineRowAppeared(_ day: CalendarDay) {
    guard !self.isRemoved, var timeline = self.timeline,
          timeline.shouldAppendPage(whenRowAppears: day) else { return }
    timeline.appendPage()
    self.timeline = timeline
  }

  /// 상세의 [기념일] 행을 누름: 기념일 목록 화면을 띄운다(낡은 저장 실패 알림창은 같은 차례에 끈다). 목록이 없거나
  /// (timeline nil) 이미 떠 있거나 지워진 뒤면 무시한다 (두 번 탭·push 중 탭).
  public func timelineRowTapped() {
    guard !self.isRemoved, self.timeline != nil, !self.isTimelinePresented else { return }
    self.isTimelineFilterSaveFailedAlertPresented = false
    self.isTimelinePresented = true
  }

  /// 기념일 목록 화면이 내려감 (뒤로 가기·스와이프의 목적지 바인딩 set(nil), App·Example 이 넘긴다). 저장 실패 알림창도 끈다
  /// (되돌린 값은 그대로). 지워진 뒤에도 끈다 (I4 예외).
  public func timelineDismissed() {
    self.isTimelinePresented = false
    self.isTimelineFilterSaveFailedAlertPresented = false
  }

  /// 목록 화면의 [100일 단위] 칩을 누름: 같은 차례에 값·목록을 바꾸고 오늘 행으로 다시 스크롤한 뒤 저장한다.
  /// 쓰기 루프를 새로 시작했으면 그 Task 를, 이미 도는 중이면(끝난 뒤 마지막 값을 쓴다) nil 을 돌려준다.
  /// 목록이 없거나(timeline nil) 지워진 뒤면 무시하고 nil.
  @discardableResult
  public func timelineHundredDaysFilterToggled() -> Task<Void, Never>? {
    self.toggleTimelineFilter(\.showsHundredDays)
  }

  /// 목록 화면의 [연 단위] 칩을 누름. `timelineHundredDaysFilterToggled()` 와 같다.
  @discardableResult
  public func timelineAnniversariesFilterToggled() -> Task<Void, Never>? {
    self.toggleTimelineFilter(\.showsAnniversaries)
  }

  /// 기념일 보기 저장 실패 알림창이 닫힘 (알림창 바인딩 set(false)). 지워진 뒤에도 끈다 (I4 예외, 화면이 이미 내린 사실).
  public func timelineFilterSaveFailedAlertDismissed() {
    self.isTimelineFilterSaveFailedAlertPresented = false
  }

  /// 폴더 관리 결과로 폴더 목록이 바뀜. 이름·색이 바뀌면 `folder` 가 따라 바뀌고, 지운 폴더면 nil(미분류)이 된다.
  /// 지워진 뒤(`isRemoved`)면 무시한다.
  public func foldersChanged(_ folders: [DDayFolder]) {
    guard !self.isRemoved else { return }
    self.folders = folders
  }

  /// 지금 값(저장 뒤면 바뀐 값)으로 편집을 연다.
  public func editButtonTapped() {
    guard !self.isRemoved else { return }
    self.onEditTapped(self.dDay)
  }

  /// 공유 시트 상태 바꾸기 (이벤트는 `DDayDetailModel+Share.swift`). 켜면 띄운 회차로 두고, 끌 때 `disappeared` 이고
  /// 띄운 회차면 한 번만 `onShareDismissed` 를 부른다 (I9).
  func setSharePresented(_ presented: Bool, disappeared: Bool = false) {
    self.isSharePresented = presented
    if presented {
      self.isShareDisappearPending = true
    } else if disappeared, self.isShareDisappearPending {
      self.isShareDisappearPending = false
      self.onShareDismissed()
    }
  }

  /// 편집 화면이 저장함. 지금 보는 디데이면 내용을 바꾸고, 사진 id 가 바뀌거나 새로 생기면 같은 차례에 `.loading` 으로 바꾸고
  /// 새 압축본 읽기 Task 를 돌려준다. 사진이 같으면 압축본 상태는 그대로(읽는 중이면 그 결과가 반영된다), 지우면 nil.
  /// 다른 디데이거나 지워진 뒤면 무시하고 nil.
  @discardableResult
  public func dDaySaved(_ dDay: DDay) -> Task<Void, Never>? {
    guard !self.isRemoved, dDay.id == self.dDay.id else { return nil }
    return self.replace(with: dDay)
  }

  /// 편집 화면이 원래 디데이 대신 새로 저장함. 원래 id 가 지금 보는 디데이면 새 디데이로 바꾸고, 사진이 있으면 새 id 로
  /// 압축본을 읽는 Task 를 돌려준다. 기념일 보기는 새 디데이의 값으로 바꾼다(I8, 도는 옛 id 쓰기의 결과는 버려진다).
  /// 다른 디데이거나 지워진 뒤면 무시하고 nil.
  @discardableResult
  public func dDaySavedAsNew(_ dDay: DDay, replacing originalID: UUID) -> Task<Void, Never>? {
    guard !self.isRemoved, originalID == self.dDay.id else { return nil }
    let filterChanged = dDay.timelineFilter != self.timelineFilter
    self.timelineFilter = dDay.timelineFilter
    self.savedTimelineFilter = dDay.timelineFilter
    return self.replace(with: dDay, rebuildsTimeline: filterChanged)
  }

  /// 편집 화면이 지움(이미 지워짐 포함). 지금 보는 디데이면 `isRemoved` 로 두고 나머지는 그대로 둔다.
  public func dDayDeleted(id: UUID) {
    guard !self.isRemoved, id == self.dDay.id else { return }
    self.isRemoved = true
  }

  // MARK: - Private

  /// 디데이를 바꾸고 카운트를 다시 계산한다. 스케줄이 바뀌거나 `rebuildsTimeline` 이면 기념일 목록을 지금 필터로 처음 범위에서
  /// 다시 만들고(I5) 다시 스크롤 신호를 올리며, 목록을 만들 수 없게 되면 목록 화면을 닫는다 (I6).
  /// 키가 바뀌면 압축본 상태를 새 사진에 맞춘다 (I1). 옛 읽기 결과는 키가 달라 버려진다 (I2).
  private func replace(with dDay: DDay, rebuildsTimeline: Bool = false) -> Task<Void, Never>? {
    let oldKey = self.currentKey
    let scheduleChanged = dDay.schedule != self.dDay.schedule
    self.dDay = dDay
    self.status = DDayStatus(schedule: dDay.schedule, today: self.currentDay)
    if scheduleChanged || rebuildsTimeline {
      self.applyTimelineFilter()
      if self.timeline == nil {
        self.isTimelinePresented = false
      }
    }
    guard self.currentKey != oldKey else { return nil }
    guard self.currentKey != nil else {
      self.largePhoto = nil
      return nil
    }
    return self.startLoading()
  }

  /// 같은 차례에 `.loading` 으로 바꾸고 지금 키로 읽기를 시작한다.
  private func startLoading() -> Task<Void, Never>? {
    guard let key = self.currentKey else { return nil }
    self.largePhoto = .loading
    return Task { await self.load(key) }
  }

  private func load(_ key: PhotoKey) async {
    let result: LargePhoto
    do {
      result = try await self.store.fetchPhoto(id: key.dDayID).map { .loaded($0) } ?? .unavailable
    } catch {
      // `.notFound` 도 실패로 둔다: 지워졌는지는 편집 결과(`dDayDeleted`)로만 안다.
      result = .failed
    }
    guard !self.isRemoved, key == self.currentKey else { return }
    self.largePhoto = result
  }

  private func refreshToday() {
    let day = self.today()
    guard day != self.currentDay else { return }
    self.currentDay = day
    self.status = DDayStatus(schedule: self.dDay.schedule, today: day)
    self.timeline = DDayTimeline(
      schedule: self.dDay.schedule,
      today: day,
      filter: self.timelineFilter,
      extendingThrough: self.timeline?.end
    )
  }

  // MARK: - 기념일 보기

  private func toggleTimelineFilter(_ kind: WritableKeyPath<DDayTimelineFilter, Bool>) -> Task<Void, Never>? {
    guard !self.isRemoved, self.timeline != nil else { return nil }
    self.timelineFilter[keyPath: kind].toggle()
    self.applyTimelineFilter()
    return self.startSavingTimelineFilter()
  }

  /// timeline 을 지금 필터로 처음 범위에서 다시 만들고(`extendingThrough` 없음: 둘 다 끈 9999 끝을 물려받지 않게)
  /// 오늘 행으로 다시 스크롤한다.
  private func applyTimelineFilter() {
    self.timeline = DDayTimeline(schedule: self.dDay.schedule, today: self.currentDay, filter: self.timelineFilter)
    self.timelineScrollGeneration += 1
  }

  private func startSavingTimelineFilter() -> Task<Void, Never>? {
    guard !self.isSavingTimelineFilter, self.timelineFilter != self.savedTimelineFilter else { return nil }
    self.isSavingTimelineFilter = true
    return Task { await self.saveTimelineFilter() }
  }

  /// 한 번에 하나씩 쓰고, 그동안 바뀐 것은 끝난 뒤 마지막 값으로 한 번 더 쓴다 (모델이 쓰기 순서를 정한다, I7).
  /// 지워진 뒤·id 가 바뀐 뒤 온 결과는 버린다(콜백·되돌림·알림창 없음: 지운 디데이·바뀌기 전 id 를 App 에 넘기지 않게.
  /// 홈·달력의 `timelineFilterSaved` 도 없는 id 는 무시한다).
  private func saveTimelineFilter() async {
    defer { self.isSavingTimelineFilter = false }
    while !self.isRemoved, self.timelineFilter != self.savedTimelineFilter {
      let id = self.dDay.id
      let target = self.timelineFilter
      do {
        let saved = try await self.store.updateTimelineFilter(id: id, target)
        guard !self.isRemoved, id == self.dDay.id else { continue }
        self.savedTimelineFilter = target
        self.onTimelineFilterSaved(saved)
      } catch {
        guard !self.isRemoved, id == self.dDay.id else { continue }
        // 그동안 더 눌러 저장된 값으로 돌아와 있으면 화면 = 저장소라 되돌릴 것도 알릴 것도 없다 (다시 스크롤·알림창 없음).
        guard self.timelineFilter != self.savedTimelineFilter else { return }
        // 모든 에러를 같게: 그동안 더 누른 것도 버리고 저장된 값으로 (화면 = 저장소).
        self.timelineFilter = self.savedTimelineFilter
        self.applyTimelineFilter()
        if self.isTimelinePresented {
          self.isTimelineFilterSaveFailedAlertPresented = true
        }
        return
      }
    }
  }
}
