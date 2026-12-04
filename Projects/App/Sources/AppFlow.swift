import AppPreferencesInterface
import CalendarFeature
import Core
import DDayEditorFeature
import DDayStoreInterface
import FolderManagerFeature
import Foundation
import HomeFeature
import LocalNotificationInterface
import Observation
import OnboardingFeature
import PhotoInterface
import ReminderFeature

/// 화면 흐름(첫 실행 안내 덮개, 홈 → 상세 push(→ 기념일 목록 push) → 편집 시트, 홈 → 달력 push → 상세 push) 상태. App 이 `@State` 로 소유한다.
///
/// - 홈의 추가 버튼은 추가 모드 편집 시트를, 카드 탭은 그 디데이의 상세 화면(NavigationStack push)을 연다.
///   상세의 [편집] 은 수정 모드 편집 시트를 연다. 시트는 NavigationStack 바깥이라 상세 위에서도 전체를 덮는다.
/// - 상세는 `detail` 하나만 둔다. 떠 있는 동안 카드 탭이 또 와도(두 번 탭, push 중 탭) 다시 열지 않는다.
///   닫힘은 `navigationDestination(item:)` 바인딩의 set(nil)(뒤로 가기·가장자리 스와이프)이 `detailDismissed()` 로 알린다.
///   세션 id 는 디데이 id 가 아니라 새 UUID 다: savedAsNew 로 디데이 id 가 바뀌어도 같은 세션이라 다시 push 하지 않는다.
/// - 시트를 열고 닫는 판단(떠 있는 동안 다시 열지 않기, 늦게 끝난 옛 편집이 새로 연 시트를 닫지 않기)은
///   Feature 의 순수 값 `DDayEditorPresentation` 이 하고, 여기서는 그 반환값대로 `editor` 를 바꾸기만 한다.
///   불변식: `editor?.id` 와 `presentation.sessionID` 는 늘 같다 (둘을 바꾸는 곳은 열기·끝남·끌어내림 세 곳뿐).
/// - 홈·상세·편집 화면은 같은 저장소를 쓴다. 편집 결과는 `dDaySaved(_:)`·`dDaySavedAsNew(_:replacing:)`·
///   `dDayDeleted(id:)` 로 홈(`HomeModel`)과 상세(`DDayDetailModel`)·달력(`CalendarModel`)에 1:1 넘기고, 모두 목록을 다시 읽지 않는다.
///   상세가 지금 보는 디데이가 지워졌는지는 상세 모델이 판단해 `isRemoved` 로 두고, 여기서는 넘긴 뒤 그 값을 보고 닫는다.
/// - 달력: 홈의 [달력으로 보기](목록이 있을 때만)가 달력 화면(`calendar`, 홈 위 push)을 연다. 달력·상세·편집·폴더 관리·앱 정보·
///   첫 실행 안내 중 하나라도 떠 있으면 열지 않는다. 달력 모델은 저장소를 읽지 않고 홈의 `visibleDDays`·`folders` 로 시작하며,
///   편집 결과·폴더 목록 변경·폴더와 함께 지운 디데이·홈 스와이프 삭제 성공을 홈·상세와 같은 차례에 `calendar?.model` 에도 넘긴다.
///   오늘은 달력 화면이 스스로 다시 구한다(복귀·자정·시간대 변경). 달력 항목 탭은 카드 탭과 같은 `openDetail` 로 상세를 연다
///   (떠 있으면 무시). 열 때 홈의 칩(`homeModel.filter`)을 `CalendarFilter` 로 바꿔 넘겨 같은 칩으로 시작하고, 달력에서 바꾼 칩은
///   읽지 않는다(홈 영향 없음). 음력 보기는 달력 모델이 `preferences` 로 읽고 쓴다. [이 날 추가]는 `calendarAddTapped` 가 그 날짜로
///   추가 편집을 연다(`AppFlow+Calendar.swift`). 상세는 `detail` 하나이고, 달력이 떠 있으면 App 이 달력 화면 안의 목적지로 달력 위에 그린다
///   (`navigationDestination(item:)` 중첩, `DDayApp`). 달력 닫힘(`calendarDismissed()`)은 상세도 지운다.
///   알림 탭 판단은 그대로다(달력은 시트가 아니다): 달력이 떠 있으면 상세가 달력 위에 열리고·바뀌고·닫힌다.
/// - 편집 화면은 열 때 "오늘"을 한 번 받아 알림 범주 판단과 추가 모드의 시작 날짜로 쓴다. 달력 [이 날 추가]면 시작 날짜는
///   고른 날(`initialDate`)이고 `today` 는 알림 범주 판단에만 쓴다.
/// - 폴더 목록은 홈이 불러온 값(`homeModel.folders`)을 상세·편집을 열 때 넘긴다 (편집 화면은 폴더를 읽지 않는다).
///   추가 모드의 기본 폴더는 홈 [+]면 홈에서 고른 칩, 달력 [이 날 추가]면 달력에서 고른 칩이다 (각 `onAddTapped` 의 인자).
/// - 편집 화면의 사진 처리(읽기·자르기·JPEG 만들기)는 앱에 하나인 `photoClient` 로 한다.
/// - 폴더 관리: 홈의 [폴더 관리](칩·툴바)가 관리 시트(NavigationStack 안쪽, 홈 위)를 열고, 그 안에서 추가·수정 폼을 push 한다.
///   관리 시트와 편집 시트는 동시에 뜨지 않는다 (관리 시트가 떠 있으면 편집을 열지 않고, 편집 시트가 떠 있으면 관리를 열지 않는다).
///   이전 관리·폼 작업이 저장소에서 끝나기 전에는 관리 시트를 다시 열지 않는다. 열고 닫는 판단은 Feature 의 순수 값
///   `FolderManagerPresentation` 이 하고, 여기서는 반환값대로 `folderManager`·`folderForm` 을 바꾸기만 한다.
///   불변식: `folderManager?.id == folderPresentation.sessionID`, `folderForm?.id == folderPresentation.formSessionID`
///   (바꾸는 곳은 열기·폼 열기·폼 끝남·폼 닫힘·시트 닫힘뿐).
///   관리 모델은 홈의 폴더 목록·디데이 수로 시작하고 저장소에서 폴더를 읽지 않는다. 폼 결과는 관리 모델(`formFinished`)로,
///   관리 결과는 홈·상세·달력에 `foldersChanged(_:)`·`dDayDeleted(id:)` 로 넘긴다. 시트·폼이 닫힌 뒤 끝난 작업의 결과도
///   세션으로 거르지 않고 그대로 넘긴다 (결과는 저장소에 이미 반영됐다). 상세가 지금 보는 디데이가 함께 지워지면 상세를 닫는다.
/// - 알림: 다시 예약하는 `reminderModel`(Feature `Reminder`, 화면 없음)을 여기서 만들어 소유한다. 앱 시작·복귀는 App 루트가,
///   디데이 변경은 여기서 알린다: 편집 결과(saved·savedAsNew·deleted, 끌어내려 닫은 뒤 늦게 끝난 옛 편집 포함), 폴더와 함께 지운
///   디데이, 홈 스와이프 삭제 성공(`.notFound` 포함). 홈·상세 반영과 시트 내림 뒤에 부르고 결과는 기다리지 않는다.
///   권한은 첫 실행 안내 ③장 [알림 받기](덮개를 내린 같은 차례, `reminderModel.notificationsRequested()`)와 예약할 알림이 있는
///   디데이(`reminder.hasScheduledReminders(for:today:)`: 적용되는 범주 중 켜진 날짜가 있음, 오늘은 그 차례의 `today()`)를 저장한
///   결과(시트를 내린 같은 차례)에서만 요청하고(미결정일 때만 `reminderModel` 이 프롬프트를 띄운다), 시작·복귀·삭제에서는 요청하지 않는다.
///   편집 화면에는 열 때 권한 거부 여부(`reminderModel.authorization == .denied`)를 넘기고, 열린 동안 권한이 바뀌면
///   (`onAuthorizationChanged`) 떠 있는 편집 모델에 다시 넘긴다. 떠 있는 첫 실행 안내에도 읽은 권한을 넘긴다(③장 버튼 모양). 편집 화면의 [설정 열기] 는
///   `reminderModel.notificationSettingsRequested()` 로 잇는다 (설정 화면은 Client 가 연다).
/// - 앱 정보: 홈의 [앱 정보]가 앱 정보 시트(`AppInfoView`)를 연다(`infoPresentationChanged`). 편집·폴더 관리 시트와 동시에
///   뜨지 않고(서로 열지 않는다), 첫 실행 안내 중에도 열지 않는다. 떠 있는 동안 온 알림 탭은 다른 시트와 같이 무시한다.
/// - 첫 실행 안내: init 에서 `preferences.hasCompletedOnboarding()` 을 동기로 읽어 표시가 없으면 `onboarding` 세션을 만든다
///   (권한은 아직 읽기 전 nil, `appLaunched` 회차가 읽으면 넘긴다). 덮개 표시는 App 루트가 `onboardingOverlay` 로 한다. ③장 버튼 결과는
///   같은 차례에 세션 id 확인 → 표시 쓰기 → `onboarding = nil`(덮개 내림, 투명도로 사라짐) → [알림 받기]면 `reminderModel.notificationsRequested()`
///   (결과는 기다리지 않는다, 프롬프트는 사라지는 덮개·홈 위에 뜬다). 중간에 앱을 끄면 표시가 없어 다음 실행에 다시 보인다.
///   안내가 떠 있는 동안 편집·폴더 관리·앱 정보는 열지 않고, 알림 탭은 시트와 같이 무시한다(보류하지 않는다).
///   덮개 아래의 홈 불러오기·알림 회차·알림 탭 구독은 그대로 돈다. 세션은 끝나면 nil 이고 이번 실행에 다시 생기지 않는다.
/// - 알림 탭: App 루트가 `reminderModel.notificationOpensObserved()` 로 구독하고, 탭한 디데이 id 가
///   `onNotificationOpened` 로 온다. 열기·보류·무시 판단은 Feature 의 순수 값 `ReminderOpenDecision` 이 하고(시트·안내 → 무시,
///   홈 불러오는 중 → 보류, 불러오기 실패 → 무시, 디데이 없음 → 떠 있는 상세 닫기, 같은 디데이 → 그대로, 다른 상세 → 바꾸기,
///   상세 없음 → 열기), 여기서는 반환값대로 `detail`·`pendingExternalOpen` 을 바꾸기만 한다. 디데이는 홈이 불러온 목록에서
///   찾는다(`homeModel.dDay(id:)`, 필터 무관·삭제 중 제외).
///   보류는 하나뿐이라 새 탭이 덮고(무시된 탭도 앞 보류를 지운다), 홈 불러오기가 끝나면(`onLoadFinished`) 성공이면 다시 판단,
///   실패면 버린다. 카드 탭은 상세가 떠 있으면 무시하지만 알림 탭은 다른 디데이 상세로 바꾼다: 새 세션 id 로 바꾸므로
///   목적지 View 가 새로 만들어지고(App 의 `.id(session.id)`) 전환·set(nil) 없이 내용이 바뀐다 (`detailDismissed()` 는
///   불리지 않는다). 바뀐 앞 상세에서 연 편집의 늦은 결과는 새 상세 모델이 id 로 걸러 화면에 닿지 않는다.
///   상세 공유 시트가 떠 있는 동안의 알림 탭도 시트와 같이 무시한다.
/// - 위젯 탭: App 루트 `onOpenURL` 이 Core `DDayWidgetLink.read` 로 읽은 목적지를 `widgetLinkOpened` 로 넘긴다
///   (`AppFlow+WidgetLink.swift`). 디데이 위젯은 알림 탭과 같은 `openDDayFromOutside` 로, 달력 위젯 날짜 칸은 Feature 의 순수 값
///   `CalendarOpenDecision` 대로 달력의 그 날을 고르거나(떠 있으면 `dayRequested`, 위 상세는 닫는다) 그 날로 달력을 연다
///   (`openCalendar(initialDay:)`, 홈 위 상세는 닫는다). 홈 불러오는 중이면 알림 탭과 같은 보류 슬롯 `pendingExternalOpen` 에
///   종류와 함께 둔다 (새 외부 열기가 종류와 무관하게 앞 보류를 덮는다).
/// - 공유 링크: App 루트 `onOpenURL` 로 받은 디데이 공유 링크는 Feature 의 순수 값 `ShareLinkInbox` 가 보류·처리를 판단하고
///   (`shareLinks.inbox`), 정상이면 받은 값으로 추가 편집을 열고 거절·새 버전이면 루트 알림창을 띄운다 (`AppFlow+ShareLink.swift`).
@MainActor
@Observable
final class AppFlow {
  let homeModel: HomeModel
  /// 알림 권한·다시 예약. App 루트가 앱 시작·복귀를 알린다.
  let reminderModel: ReminderModel
  private(set) var detail: DetailSession?
  /// 떠 있는 달력 화면 (홈 위 push). 상세는 그 위에 push 된다.
  private(set) var calendar: CalendarSession?
  private(set) var editor: EditorSession?
  private(set) var folderManager: FolderManagerSession?
  private(set) var folderForm: FolderFormSession?
  /// 앱 정보 시트가 떠 있음.
  private(set) var isInfoPresented = false
  /// 떠 있는(또는 첫 화면에 띄울) 첫 실행 안내. init 에서 표시를 읽어 정하고, 끝나면 nil. 다시 생기지 않는다.
  private(set) var onboarding: OnboardingSession?
  /// 받은 공유 링크의 보류·알림창·받은 편집 기다림 (`AppFlow+ShareLink.swift`, 이름 있는 이벤트로만 바뀐다).
  let shareLinks = ShareLinkState()

  @ObservationIgnored private var presentation = DDayEditorPresentation()
  @ObservationIgnored private var folderPresentation = FolderManagerPresentation()
  /// 마지막으로 만든 관리·폼 모델. 세션을 닫아도 지우지 않고 새로 열 때 덮는다 (이전 작업이 끝났는지 보려고).
  @ObservationIgnored private var lastFolderManagerModel: FolderManagerModel?
  @ObservationIgnored private var lastFolderFormModel: FolderFormModel?
  @ObservationIgnored private let store: any DDayStoreClient
  @ObservationIgnored private let photoClient: any PhotoClient
  /// 첫 실행 안내를 끝냈다는 표시 (동기 읽기·쓰기).
  @ObservationIgnored private let preferences: any AppPreferencesClient
  @ObservationIgnored private let today: @MainActor () -> CalendarDay
  /// 홈이 불러오는 중에 온 외부 열기(알림 탭·위젯 탭, 마지막 하나). 홈 불러오기가 끝나면 성공이면 종류대로 다시 판단하고 지운다.
  /// 화면에 보이지 않는 값이라 관찰하지 않는다. 바꾸는 곳은 `pendingOpenChanged(_:)` 뿐이다.
  @ObservationIgnored private(set) var pendingExternalOpen: ExternalOpen?

  init(
    store: any DDayStoreClient,
    photoClient: any PhotoClient,
    notifications: any LocalNotificationClient,
    preferences: any AppPreferencesClient,
    today: @escaping @MainActor () -> CalendarDay
  ) {
    // 홈·알림 콜백이 self 를 강하게 잡지 않도록 약한 참조 상자를 넘기고 init 끝에서 채운다.
    let flowReference = WeakAppFlowReference()
    self.store = store
    self.photoClient = photoClient
    self.preferences = preferences
    self.today = today
    self.homeModel = HomeModel(
      store: store,
      today: today,
      onAddTapped: { folderID in flowReference.flow?.openEditor(.add, defaultFolderID: folderID) },
      onDDaySelected: { flowReference.flow?.openDetail($0) },
      onFolderManagerTapped: { flowReference.flow?.openFolderManager() },
      onCalendarTapped: { flowReference.flow?.openCalendar() },
      onInfoTapped: { flowReference.flow?.infoPresentationChanged(true) },
      onDDayDeleted: { flowReference.flow?.homeDDayDeleted($0) },
      onLoadFinished: { flowReference.flow?.homeLoadFinished(succeeded: $0) }
    )
    self.reminderModel = ReminderModel(
      store: store,
      notifications: notifications,
      now: { Date() },
      timeZone: { .autoupdatingCurrent },
      onAuthorizationChanged: { flowReference.flow?.notificationAuthorizationChanged($0) },
      onNotificationOpened: { flowReference.flow?.notificationOpened($0) }
    )
    // 첫 화면을 정하려고 표시를 동기로 읽는다 (UserDefaults, 실패 없음).
    if !preferences.hasCompletedOnboarding() {
      let sessionID = UUID()
      self.onboarding = OnboardingSession(id: sessionID, model: OnboardingModel(
        // 아직 읽기 전. `appLaunched` 회차가 읽으면 `notificationAuthorizationChanged` 로 넘긴다.
        notificationAuthorization: nil,
        onFinished: { flowReference.flow?.onboardingFinished($0, sessionID: sessionID) }
      ))
    }
    flowReference.flow = self
  }

  /// 시트 바인딩의 set(nil): 끌어내려 닫힘. 떠 있던 세션이면 먼저 editor 를 nil 로 두고 그 모델에 `sheetDismissed()` 를 알린다.
  /// 이미 닫혔으면(프로그램으로 nil 로 바꾼 뒤 다시 불림) `dismissed()` 가 nil 이라 아무것도 하지 않는다.
  /// 받은 편집이 시간 안에 나타나지 않을 때(`sharedEditorAppearanceTimedOut`, 시트가 뜨지 않아 `onDismiss` 없음)도 부른다.
  func editorSheetDismissed() {
    guard let dismissedID = self.presentation.dismissed(), let session = self.editor else { return }
    assert(session.id == dismissedID, "editor 와 presentation 의 세션이 어긋났다")
    self.editor = nil
    session.model.sheetDismissed()
  }

  /// 관리 시트 바인딩의 set(nil): 닫힘 ([닫기]·끌어내림). 시트와 폼을 내린다. 저장소 작업·콜백은 끝까지 돈다.
  /// 이미 닫혔으면 아무것도 하지 않는다.
  func folderManagerDismissed() {
    guard self.folderPresentation.dismissed() != nil else { return }
    self.folderManager = nil
    self.folderForm = nil
  }

  /// 폼 바인딩의 set(nil): 뒤로 가기. 저장 중이 아니면 입력은 버린다. 이미 닫혔으면 아무것도 하지 않는다.
  func folderFormDismissed() {
    guard self.folderPresentation.formDismissed() != nil else { return }
    self.folderForm = nil
  }

  /// 앱 정보 시트: 홈의 [앱 정보](true. 편집·관리 시트나 첫 실행 안내가 떠 있으면 무시)와 시트 바인딩의 set(false)(닫기·끌어내림).
  func infoPresentationChanged(_ isPresented: Bool) {
    guard !isPresented || (self.editor == nil && self.folderManager == nil && self.onboarding == nil) else { return }
    self.isInfoPresented = isPresented
  }

  /// 상세 바인딩의 set(nil): 뒤로 가기·가장자리 스와이프로 닫힘. 이미 nil 이면(프로그램으로 닫은 뒤 다시 불림) 아무것도 하지 않는다.
  func detailDismissed() {
    guard self.detail != nil else { return }
    self.detail = nil
  }

  /// 달력 바인딩의 set(nil): 뒤로 가기·스와이프 등. 달력 위 상세도 함께 빠지므로 `detail` 도 지운다
  /// (남기면 홈 쪽 상세 바인딩이 그 세션을 돌려 홈 위에 상세가 저절로 push 된다). 이미 nil 이면 아무것도 하지 않는다.
  func calendarDismissed() {
    guard self.calendar != nil else { return }
    self.calendar = nil
    self.detail = nil
  }

  /// 홈의 [달력으로 보기]·달력 위젯 날짜 칸 탭(`AppFlow+WidgetLink.swift`): 달력을 연다.
  /// 달력·상세·시트·첫 실행 안내가 떠 있으면(두 번 탭·push 중 탭·늦은 콜백) 무시한다.
  /// - Parameter initialDay: 처음 고를 날 (달력 위젯 날짜 칸). nil 이면 오늘. 칩은 둘 다 홈 칩으로 시작한다.
  func openCalendar(initialDay: CalendarDay? = nil) {
    guard self.calendar == nil, self.detail == nil, self.editor == nil, !self.folderPresentation.isPresented,
          !self.isInfoPresented, self.onboarding == nil else { return }
    let sessionID = UUID()
    let model = CalendarModel(
      dDays: self.homeModel.visibleDDays,
      folders: self.homeModel.folders,
      today: self.today,
      onDDaySelected: { [weak self] dDay in self?.openDetail(dDay) }, // 카드 탭과 같다
      filter: CalendarFilter(self.homeModel.filter), // 홈 → 달력 한 방향, 열 때 한 번
      preferences: self.preferences,
      onAddTapped: { [weak self] day, folderID in
        self?.calendarAddTapped(day: day, folderID: folderID, sessionID: sessionID)
      },
      initialDay: initialDay
    )
    self.calendar = CalendarSession(id: sessionID, model: model)
  }

  /// 외부 열기(알림·위젯 탭) 보류를 바꾼다. 알림 탭 판단(AppFlow+NotificationOpen.swift)·위젯 탭 판단(AppFlow+WidgetLink.swift)만 부른다.
  func pendingOpenChanged(_ open: ExternalOpen?) {
    self.pendingExternalOpen = open
  }

  /// 그 디데이의 새 상세 세션을 연다 (떠 있으면 새 세션으로 바꾼다). 카드 탭·달력 항목 탭(`openDetail`)·알림 탭이 부른다.
  func presentDetail(_ dDay: DDay) {
    let model = DDayDetailModel(
      dDay: dDay,
      folders: self.homeModel.folders,
      store: self.store,
      today: self.today,
      onEditTapped: { [weak self] in self?.openEditor(.edit($0)) },
      onTimelineFilterSaved: { [weak self] in self?.timelineFilterSaved($0) },
      onShareDismissed: { [weak self] in self?.drainShareLink() } // 공유 시트가 다 내려감: 보류한 공유 링크
    )
    self.detail = DetailSession(id: UUID(), model: model)
  }

  /// - Parameter defaultFolderID: 추가 모드의 처음 폴더 (홈·달력에서 고른 칩). 수정 모드는 쓰지 않는다.
  /// - Parameter initialDate: 추가 모드의 처음 날짜 (달력 [이 날 추가]). nil 이면 오늘. `today` 는 늘 오늘(알림 범주 판단).
  /// - Parameter sharedContent: 받은 공유 링크의 내용 (추가 모드, `drainShareLink`). 세션에도 두어 같은 링크를 거른다.
  func openEditor(
    _ mode: DDayEditorMode, defaultFolderID: UUID? = nil, initialDate: CalendarDay? = nil,
    sharedContent: DDayShareContent? = nil
  ) {
    // 관리·앱 정보 시트나 첫 실행 안내가 떠 있으면 편집을 열지 않는다 (시트는 동시에 뜨지 않는다).
    guard self.onboarding == nil, !self.folderPresentation.isPresented, !self.isInfoPresented else { return }
    guard let sessionID = self.presentation.open(newID: UUID()) else { return }
    let model = DDayEditorModel(
      mode: mode,
      store: self.store,
      photoClient: self.photoClient,
      today: self.today(),
      initialDate: initialDate,
      sharedContent: sharedContent,
      folders: self.homeModel.folders,
      defaultFolderID: defaultFolderID,
      isNotificationDenied: self.reminderModel.authorization == .denied,
      onNotificationSettingsTapped: { [weak self] in
        guard let reminderModel = self?.reminderModel else { return }
        Task { await reminderModel.notificationSettingsRequested() }
      },
      onFinished: { [weak self] outcome in
        self?.editorFinished(outcome, sessionID: sessionID)
      }
    )
    self.editor = EditorSession(id: sessionID, model: model, sharedContent: sharedContent)
  }

  /// 떠 있는 세션의 결과면 시트를 내리고, 끌어내려 닫은 뒤 늦게 끝난 옛 세션이면 결과만 넘긴다.
  /// 결과는 홈과 (떠 있으면) 상세·달력에 넘기고, 상세가 지금 보는 디데이가 지워졌으면 상세를 닫는다.
  /// 그 뒤 알림을 다시 예약한다 (알림 날짜가 켜진 디데이를 저장했으면 권한 요청과 함께, 취소면 하지 않는다).
  private func editorFinished(_ outcome: DDayEditorOutcome, sessionID: UUID) {
    if self.presentation.finished(sessionID: sessionID) {
      self.editor = nil
    }
    switch outcome {
    case let .saved(dDay):
      self.homeModel.dDaySaved(dDay)
      self.detail?.model.dDaySaved(dDay)
      self.calendar?.model.dDaySaved(dDay)
    case let .savedAsNew(dDay, replacing: originalID):
      self.homeModel.dDaySavedAsNew(dDay, replacing: originalID)
      self.detail?.model.dDaySavedAsNew(dDay, replacing: originalID)
      self.calendar?.model.dDaySavedAsNew(dDay, replacing: originalID)
    case let .deleted(id):
      // 삭제, 또는 원래 디데이가 저장소에 없다고 안 뒤 저장 없이 닫음.
      self.homeModel.dDayDeleted(id: id)
      self.detail?.model.dDayDeleted(id: id)
      self.calendar?.model.dDayDeleted(id: id)
    case .cancelled:
      break
    }
    // 시트 내림과 같은 차례에 아래 상세도 닫는다.
    if self.detail?.model.isRemoved == true {
      self.detail = nil
    }
    // 시트를 내린 같은 차례에 부르므로 권한 프롬프트는 시트 위가 아니라 내려가는 중·뒤의 화면 위에 뜬다.
    switch outcome {
    case let .saved(dDay), let .savedAsNew(dDay, replacing: _):
      let hasReminders = dDay.reminder.hasScheduledReminders(for: dDay.schedule, today: self.today())
      self.rescheduleReminders(requestAuthorizationIfNeeded: hasReminders)
    case .deleted:
      self.rescheduleReminders(requestAuthorizationIfNeeded: false)
    case .cancelled:
      break
    }
  }

  /// 첫 실행 안내 ③장 버튼. 떠 있는 세션일 때만: 표시 쓰기 → 덮개 내림 → ([알림 받기]면) 권한 요청 회차.
  /// 같은 차례에 덮개를 내리고 요청하므로 프롬프트는 사라지는 덮개·홈 위에 뜬다. 결과는 기다리지 않는다.
  private func onboardingFinished(_ outcome: OnboardingOutcome, sessionID: UUID) {
    guard self.onboarding?.id == sessionID else { return }
    self.preferences.markOnboardingCompleted()
    self.onboarding = nil
    if outcome == .requestNotifications {
      let reminderModel = self.reminderModel
      Task { await reminderModel.notificationsRequested() }
    }
    self.drainShareLink() // 안내 중 받은 공유 링크 (편집 시트가 권한 프롬프트와 함께 뜰 수 있다)
  }
}

extension AppFlow {
  /// 홈의 [폴더 관리]: 관리 시트를 연다. 떠 있거나, 편집·앱 정보 시트나 첫 실행 안내가 떠 있거나,
  /// 이전 관리·폼 작업이 끝나지 않았으면 무시한다.
  private func openFolderManager() {
    guard self.onboarding == nil, !self.isInfoPresented else { return }
    let isPreviousWorkInFlight = self.lastFolderManagerModel?.isBusy == true
      || self.lastFolderFormModel?.phase == .saving
    guard let sessionID = self.folderPresentation.open(
      newID: UUID(),
      isEditorPresented: self.editor != nil,
      isPreviousWorkInFlight: isPreviousWorkInFlight
    ) else { return }
    // 관리 모델의 폼 열기 콜백이 모델 자신을 넘기도록 약한 상자를 쓰고 만든 뒤 채운다 (순환 참조 없음).
    let managerReference = WeakFolderManagerReference()
    let model = FolderManagerModel(
      folders: self.homeModel.folders,
      dDayCounts: self.homeModel.folderDDayCounts,
      store: self.store,
      onAddTapped: { [weak self] in
        guard let manager = managerReference.model else { return }
        self?.openFolderForm(.add, managerSessionID: sessionID, manager: manager)
      },
      onEditTapped: { [weak self] folder in
        guard let manager = managerReference.model else { return }
        self?.openFolderForm(.edit(folder), managerSessionID: sessionID, manager: manager)
      },
      onFoldersChanged: { [weak self] folders in
        self?.homeModel.foldersChanged(folders)
        self?.detail?.model.foldersChanged(folders)
        self?.calendar?.model.foldersChanged(folders)
      },
      onDDayDeleted: { [weak self] id in
        self?.folderDDayDeleted(id: id)
      }
    )
    managerReference.model = model
    self.lastFolderManagerModel = model
    self.folderManager = FolderManagerSession(id: sessionID, model: model)
  }

  /// 관리 화면의 [새 폴더]·행 탭: 폼을 push 한다. 그 관리 세션이 떠 있고 폼이 없을 때만 연다.
  /// 폼 결과 클로저는 관리 모델을 강하게 잡는다 (관리 세션이 닫힌 뒤 와도 관리 모델 → 홈으로 넘긴다).
  private func openFolderForm(_ mode: FolderFormMode, managerSessionID: UUID, manager: FolderManagerModel) {
    guard let formSessionID = self.folderPresentation.openForm(newID: UUID(), managerSessionID: managerSessionID)
    else { return }
    let model = FolderFormModel(mode: mode, store: self.store) { [weak self] outcome in
      self?.folderFormFinished(outcome, formSessionID: formSessionID, manager: manager)
    }
    self.lastFolderFormModel = model
    self.folderForm = FolderFormSession(id: formSessionID, model: model)
  }

  /// 떠 있는 폼이면 pop 하고, 결과는 늘 관리 모델에 넘긴다 (관리 모델이 홈·상세에 넘긴다).
  private func folderFormFinished(_ outcome: FolderFormOutcome, formSessionID: UUID, manager: FolderManagerModel) {
    if self.folderPresentation.formFinished(formSessionID: formSessionID) {
      self.folderForm = nil
    }
    manager.formFinished(outcome)
  }
}
