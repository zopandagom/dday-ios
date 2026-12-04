import AppPreferencesInterface
import Core
import DDayStoreInterface
import Foundation
import Observation

/// 달력 화면 상태. 저장소를 읽지 않고, App 이 홈이 불러온 디데이·폴더를 넘기고 편집·폴더 결과를 이벤트로 넘긴다.
/// - 월 그리드(`grid`)와 보이는 달의 날짜별 항목(`entriesByDay`, `CalendarEntryBuilder`)을 들고, 고른 날의 항목을 보인다.
/// - 모든 이벤트는 동기이고 같은 차례에 상태를 바꾼다 (await 지점 없음). 로딩·실패 상태가 없다.
/// - "오늘"은 주입한 `today` 로 구하고, 앱 복귀·날짜 변경·시간대 변경 때 다시 구해 바뀌었을 때만 오늘 칸을 옮긴다
///   (보이는 달·고른 날은 그대로).
/// - 항목을 누르면 `onDDaySelected` 로 그 디데이를 넘긴다 (상세를 열지는 App 이 정한다).
/// - 기념일 보기 저장 결과(`timelineFilterSaved`)는 받은 디데이의 체크만 바꾼다 (다음에 상세를 열 때 쓰는 값).
///   체크는 이 이벤트로만 바뀌고, 편집 결과(`dDaySaved`)는 가진 디데이의 체크를 둔다.
/// - 칩 필터(`filter`)는 App 이 열 때 홈의 필터로 시작하고, 여기서 바꾼 값은 App 이 읽지 않는다 (홈에 영향 없음).
///   점·고른 날 목록 모두 필터를 따른다. 고른 폴더가 지워지면 전체로 돌아간다.
/// - 달 넘김: [이전 달]·[다음 달]·[오늘]·연월 창(`monthTitleTapped` → 연도 좌우·달 고르기).
///   연월 창 상태는 열 때 연도를 보이는 달의 연도로 덮고, 다른 이벤트는 건드리지 않는다.
/// - [음력 보기](`showsLunar`)는 만들 때 `AppPreferencesClient` 에서 동기로 한 번 읽고, 바꾸면 같은 차례에 남긴다.
///   켜져 있으면 보이는 달 칸의 음력(`lunarDays`)을 달이 바뀔 때마다 다시 구한다 (변환 범위 밖 날짜는 키 없음).
/// - 위젯 날짜 칸 탭은 App 이 `CalendarOpenDecision` 으로 정해, 달력을 새로 열면 `initialDay`, 떠 있으면 `dayRequested` 로
///   그 날의 달·그 날을 고른다 (필터·연월 창은 그대로).
/// - [이 날 추가](`addOnDayTapped`)는 고른 날이 편집기 날짜 범위(`KoreanLunarCalendar.supportedSolarRange`) 안일 때만
///   `onAddTapped` 로 고른 날과 기본 폴더(필터가 폴더면 그 id)를 넘긴다 (편집기를 열지는 App 이 정한다).
///
/// 불변식: C1 `month.contains(selectedDay)`. C2 `entriesByDay` 의 키는 모두 `month` 안.
/// C3 `entriesByDay == CalendarEntryBuilder.entries(dDays: CalendarFilter.dDays(dDays, matching: filter, folders:), …)`
/// (모든 이벤트 끝에서). C4 `filter` 가 `.folder(id)` 면 `folders` 에 id 가 있다.
/// C5 `lunarDays == (showsLunar ? CalendarLunar.days(in: month) : [:])`.
@MainActor
@Observable
public final class CalendarModel {
  /// 보이는 달.
  public private(set) var month: CalendarMonth
  /// 고른 날. 늘 `month` 안이다 (C1).
  public private(set) var selectedDay: CalendarDay
  /// 마지막으로 구한 오늘 (오늘 칸 표시).
  public private(set) var today: CalendarDay
  /// 보이는 달의 날짜별 항목. `month`·`dDays`·`folders`·`today` 가 바뀔 때만 다시 만든다.
  public private(set) var entriesByDay: [CalendarDay: [CalendarEntry]]
  /// 받은 디데이 (홈 목록과 같은 값을 App 이 넘기고 결과 이벤트로 맞춘다). 순서는 의미 없음.
  public private(set) var dDays: [DDay]
  /// 폴더 목록 (항목의 폴더 배지·점 색, 칩 줄).
  public private(set) var folders: [DDayFolder]
  /// 칩 필터 (C4).
  public private(set) var filter: CalendarFilter
  /// 연월 창이 열려 있음.
  public private(set) var isMonthPickerPresented = false
  /// 연월 창에서 보는 연도 (1...9999). 닫혀 있을 때 값은 의미 없고, 열 때 보이는 달의 연도로 덮는다.
  public private(set) var monthPickerYear: Int
  /// [음력 보기] 켬.
  public private(set) var showsLunar: Bool
  /// 보이는 달 칸의 음력 (C5). 꺼져 있으면 비어 있고, 변환 범위 밖 날짜는 키가 없다.
  public private(set) var lunarDays: [CalendarDay: LunarDate]

  /// 보이는 달의 그리드.
  public var grid: CalendarMonthGrid { CalendarMonthGrid(month: self.month) }

  /// 고른 날의 항목 (없으면 []).
  public var selectedEntries: [CalendarEntry] { self.entriesByDay[self.selectedDay] ?? [] }

  /// 고른 날에 [이 날 추가]를 둘지: 편집기가 고를 수 있는 양력 범위(1900-01-31 ~ 2050-12-31) 안일 때만.
  public var canAddOnSelectedDay: Bool { KoreanLunarCalendar.supportedSolarRange.contains(self.selectedDay) }

  /// [오늘]을 누를 수 있음. 이미 오늘을 고른 상태(보이는 달도 오늘의 달, C1)면 할 일이 없어 막는다.
  public var canGoToToday: Bool { self.selectedDay != self.today }

  /// 연월 창 [이전 해]를 누를 수 있음.
  public var monthPickerCanGoBack: Bool { self.monthPickerYear > Self.minimumYear }

  /// 연월 창 [다음 해]를 누를 수 있음.
  public var monthPickerCanGoForward: Bool { self.monthPickerYear < Self.maximumYear }

  /// `CalendarMonth` 의 연도 범위.
  private static let minimumYear = 1
  private static let maximumYear = 9999

  @ObservationIgnored private let todayProvider: @MainActor () -> CalendarDay
  @ObservationIgnored private let onDDaySelected: @MainActor (DDay) -> Void
  @ObservationIgnored private let preferences: any AppPreferencesClient
  @ObservationIgnored private let onAddTapped: @MainActor (_ day: CalendarDay, _ folderID: UUID?) -> Void

  /// 오늘을 한 번 구해 보이는 달 = 오늘의 달, 고른 날 = 오늘로 시작한다. `initialDay` 를 주면 그 날의 달·그 날로 시작한다.
  /// - Parameters:
  ///   - filter: 처음 칩 필터 (App 이 홈의 필터를 넘긴다). `.folder(id)` 인데 `folders` 에 없으면 전체.
  ///   - preferences: [음력 보기] 값을 읽고 남긴다 (init 에서 동기로 한 번 읽는다).
  ///   - onAddTapped: [이 날 추가] — 고른 날과 기본 폴더 id (필터가 폴더가 아니면 nil).
  ///   - initialDay: 처음 고를 날 (위젯 날짜 칸 탭). nil 이면 오늘.
  public init(
    dDays: [DDay],
    folders: [DDayFolder],
    today: @escaping @MainActor () -> CalendarDay,
    onDDaySelected: @escaping @MainActor (DDay) -> Void,
    filter: CalendarFilter = .all,
    preferences: any AppPreferencesClient,
    onAddTapped: @escaping @MainActor (_ day: CalendarDay, _ folderID: UUID?) -> Void = { _, _ in },
    initialDay: CalendarDay? = nil
  ) {
    let day = today()
    let selected = initialDay ?? day
    let month = CalendarMonth(containing: selected)
    let filter = Self.validFilter(filter, folders: folders)
    let showsLunar = preferences.showsLunarInCalendar()
    self.month = month
    self.selectedDay = selected
    self.today = day
    self.dDays = dDays
    self.folders = folders
    self.filter = filter
    self.monthPickerYear = month.year
    self.showsLunar = showsLunar
    self.lunarDays = showsLunar ? CalendarLunar.days(in: month) : [:]
    self.entriesByDay = CalendarEntryBuilder.entries(
      dDays: CalendarFilter.dDays(dDays, matching: filter, folders: folders),
      folders: folders,
      month: month,
      today: day
    )
    self.todayProvider = today
    self.onDDaySelected = onDDaySelected
    self.preferences = preferences
    self.onAddTapped = onAddTapped
  }

  // MARK: - 달·날짜

  /// 이전 달. 1년 1월이면 무시.
  public func previousMonthTapped() {
    self.showMonth(self.month.adding(months: -1))
  }

  /// 다음 달. 9999년 12월이면 무시.
  public func nextMonthTapped() {
    self.showMonth(self.month.adding(months: 1))
  }

  /// 오늘의 달로 가서 오늘을 고른다 (오늘은 다시 구하지 않는다). 이미 같으면 바뀌는 것이 없다.
  public func todayButtonTapped() {
    let month = CalendarMonth(containing: self.today)
    if self.selectedDay != self.today {
      self.selectedDay = self.today
    }
    if self.month != month {
      self.month = month
      self.rebuild()
      self.rebuildLunar()
    }
  }

  /// 날짜 칸을 고른다. 보이는 달 밖의 날짜면 무시.
  public func daySelected(_ day: CalendarDay) {
    guard self.month.contains(day), day != self.selectedDay else { return }
    self.selectedDay = day
  }

  /// 그 날을 보여 달라는 요청 (위젯 날짜 칸 탭, 달력이 이미 떠 있을 때). 그 날의 달로 바꾸고(다른 달이면 점·음력을 다시
  /// 구한다) 그 날을 고른다. 칩 필터·연월 창 상태는 건드리지 않는다.
  public func dayRequested(_ day: CalendarDay) {
    let month = CalendarMonth(containing: day)
    if month != self.month {
      self.month = month
      self.selectedDay = day
      self.rebuild()
      self.rebuildLunar()
    } else if day != self.selectedDay {
      self.selectedDay = day
    }
  }

  /// 항목을 눌렀다. 받은 디데이에 그 id 가 있으면 `onDDaySelected` 로 넘긴다.
  public func entryTapped(dDayID: UUID) {
    guard let dDay = self.dDays.first(where: { $0.id == dDayID }) else { return }
    self.onDDaySelected(dDay)
  }

  // MARK: - 연월 창

  /// 달 제목을 눌렀다: 연월 창을 보이는 달의 연도로 연다. 이미 열려 있으면 무시한다 (보던 연도를 덮지 않는다).
  public func monthTitleTapped() {
    guard !self.isMonthPickerPresented else { return }
    self.monthPickerYear = self.month.year
    self.isMonthPickerPresented = true
  }

  /// 연월 창 [이전 해]. 닫혀 있거나 1년이면 무시.
  public func monthPickerPreviousYearTapped() {
    guard self.isMonthPickerPresented, self.monthPickerCanGoBack else { return }
    self.monthPickerYear -= 1
  }

  /// 연월 창 [다음 해]. 닫혀 있거나 9999년이면 무시.
  public func monthPickerNextYearTapped() {
    guard self.isMonthPickerPresented, self.monthPickerCanGoForward else { return }
    self.monthPickerYear += 1
  }

  /// 연월 창에서 달(1...12)을 골랐다: 창을 닫고, 지금 달과 다르면 그 달로 간다
  /// (고른 날은 이전·다음 달과 같다: 그 달에 오늘이 있으면 오늘, 없으면 1일). 닫혀 있거나 없는 달이면 무시.
  public func monthPickerMonthTapped(_ month: Int) {
    guard self.isMonthPickerPresented,
          let picked = CalendarMonth(year: self.monthPickerYear, month: month) else { return }
    self.isMonthPickerPresented = false
    if picked != self.month {
      self.showMonth(picked)
    }
  }

  /// 연월 창이 닫혔다 (바깥 탭 등, popover 바인딩 set(false)). 이미 닫혀 있으면 무시.
  public func monthPickerDismissed() {
    guard self.isMonthPickerPresented else { return }
    self.isMonthPickerPresented = false
  }

  // MARK: - 필터

  /// 칩을 골랐다. 없는 폴더·같은 값이면 무시. 보이는 달·고른 날·음력은 그대로 두고 점·목록만 다시 만든다.
  public func filterSelected(_ filter: CalendarFilter) {
    guard filter != self.filter, Self.validFilter(filter, folders: self.folders) == filter else { return }
    self.filter = filter
    self.rebuild()
  }

  // MARK: - 음력

  /// [음력 보기] 켬/끔. 지금 값과 같으면 무시하고(바인딩이 같은 값으로 다시 와도 뒤집히지 않는다),
  /// 다르면 바꾸고 남긴 뒤 보이는 달의 음력을 다시 구한다.
  public func lunarToggled(_ isOn: Bool) {
    guard isOn != self.showsLunar else { return }
    self.showsLunar = isOn
    self.preferences.setShowsLunarInCalendar(isOn)
    self.rebuildLunar()
  }

  // MARK: - 추가

  /// [이 날 추가]. 고른 날이 편집기 범위 밖이면 무시. 기본 폴더는 필터가 폴더면 그 id, 아니면 nil (홈 [+] 와 같다).
  public func addOnDayTapped() {
    guard self.canAddOnSelectedDay else { return }
    let folderID: UUID? = if case let .folder(id) = self.filter {
      id
    } else {
      nil
    }
    self.onAddTapped(self.selectedDay, folderID)
  }

  // MARK: - 오늘

  /// 앱이 다시 활성화됨. 오늘이 바뀌었으면 오늘 칸만 옮긴다.
  public func sceneBecameActive() {
    self.refreshToday()
  }

  /// 날짜·시간대가 바뀜. 오늘이 바뀌었으면 오늘 칸만 옮긴다.
  public func calendarDayChanged() {
    self.refreshToday()
  }

  // MARK: - 결과 이벤트 (App 이 편집·폴더 결과를 넘긴다)

  /// 디데이 저장 (수정 또는 추가). 같은 id 가 있으면 바꾸고 없으면 넣는다. 바꿀 때 체크는 가진 값을 둔다: 체크는
  /// `timelineFilterSaved` 로만 바뀐다 (편집 결과의 체크는 먼저 온 체크 저장 결과보다 낡았을 수 있다).
  public func dDaySaved(_ dDay: DDay) {
    if let index = self.dDays.firstIndex(where: { $0.id == dDay.id }) {
      self.dDays[index] = dDay.withTimelineFilter(self.dDays[index].timelineFilter)
    } else {
      self.dDays.append(dDay)
    }
    self.rebuild()
  }

  /// 새 디데이로 저장 (`originalID` 를 빼고 새 디데이를 넣는다).
  public func dDaySavedAsNew(_ dDay: DDay, replacing originalID: UUID) {
    self.dDays.removeAll { $0.id == originalID || $0.id == dDay.id }
    self.dDays.append(dDay)
    self.rebuild()
  }

  /// 기념일 보기(상세 목록 체크) 저장 성공. 가진 디데이의 `timelineFilter` 만 바꾸고 다른 필드는 그대로 둔다 (체크 저장이
  /// 돌려준 DDay 의 제목·스케줄·폴더는 쓰기가 행을 읽은 순간 값이라 겹친 편집 저장보다 낡았을 수 있다). 없는 id 면 무시
  /// (지운 디데이를 되살리지 않는다). 점·목록은 체크를 쓰지 않아 그대로이고, 항목의 DDay 값만 맞추려고 다시 만든다 (C3).
  public func timelineFilterSaved(id: UUID, filter: DDayTimelineFilter) {
    guard let index = self.dDays.firstIndex(where: { $0.id == id }) else { return }
    self.dDays[index] = self.dDays[index].withTimelineFilter(filter)
    self.rebuild()
  }

  /// 디데이 삭제. 없는 id 면 무시.
  public func dDayDeleted(id: UUID) {
    guard self.dDays.contains(where: { $0.id == id }) else { return }
    self.dDays.removeAll { $0.id == id }
    self.rebuild()
  }

  /// 폴더 목록이 바뀜 (이름·색·아이콘·순서, 지운 폴더의 디데이는 미분류로 보인다). 고른 폴더가 지워졌으면 전체로.
  public func foldersChanged(_ folders: [DDayFolder]) {
    self.folders = folders
    self.filter = Self.validFilter(self.filter, folders: folders)
    self.rebuild()
  }

  // MARK: - 내부

  private func showMonth(_ month: CalendarMonth?) {
    guard let month else { return }
    self.month = month
    self.selectedDay = month.contains(self.today) ? self.today : month.firstDay
    self.rebuild()
    self.rebuildLunar()
  }

  private func refreshToday() {
    let day = self.todayProvider()
    guard day != self.today else { return }
    self.today = day
    self.rebuild()
  }

  private func rebuild() {
    self.entriesByDay = CalendarEntryBuilder.entries(
      dDays: CalendarFilter.dDays(self.dDays, matching: self.filter, folders: self.folders),
      folders: self.folders,
      month: self.month,
      today: self.today
    )
  }

  /// 보이는 달의 음력 (C5). 꺼져 있으면 비운다.
  private func rebuildLunar() {
    self.lunarDays = self.showsLunar ? CalendarLunar.days(in: self.month) : [:]
  }

  /// `.folder(id)` 인데 `folders` 에 없으면 전체 (C4).
  private static func validFilter(_ filter: CalendarFilter, folders: [DDayFolder]) -> CalendarFilter {
    if case let .folder(id) = filter, !folders.contains(where: { $0.id == id }) {
      return .all
    }
    return filter
  }
}
