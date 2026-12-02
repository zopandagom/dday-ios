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
///
/// 불변식: C1 `month.contains(selectedDay)`. C2 `entriesByDay` 의 키는 모두 `month` 안.
/// C3 `entriesByDay == CalendarEntryBuilder.entries(dDays:folders:month:today:)` (모든 이벤트 끝에서).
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
  /// 폴더 목록 (항목의 폴더 배지·점 색).
  public private(set) var folders: [DDayFolder]

  /// 보이는 달의 그리드.
  public var grid: CalendarMonthGrid { CalendarMonthGrid(month: self.month) }

  /// 고른 날의 항목 (없으면 []).
  public var selectedEntries: [CalendarEntry] { self.entriesByDay[self.selectedDay] ?? [] }

  @ObservationIgnored private let todayProvider: @MainActor () -> CalendarDay
  @ObservationIgnored private let onDDaySelected: @MainActor (DDay) -> Void

  /// 오늘을 한 번 구해 보이는 달 = 오늘의 달, 고른 날 = 오늘로 시작한다.
  public init(
    dDays: [DDay],
    folders: [DDayFolder],
    today: @escaping @MainActor () -> CalendarDay,
    onDDaySelected: @escaping @MainActor (DDay) -> Void
  ) {
    let day = today()
    let month = CalendarMonth(containing: day)
    self.month = month
    self.selectedDay = day
    self.today = day
    self.dDays = dDays
    self.folders = folders
    self.entriesByDay = CalendarEntryBuilder.entries(dDays: dDays, folders: folders, month: month, today: day)
    self.todayProvider = today
    self.onDDaySelected = onDDaySelected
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
    }
  }

  /// 날짜 칸을 고른다. 보이는 달 밖의 날짜면 무시.
  public func daySelected(_ day: CalendarDay) {
    guard self.month.contains(day), day != self.selectedDay else { return }
    self.selectedDay = day
  }

  /// 항목을 눌렀다. 받은 디데이에 그 id 가 있으면 `onDDaySelected` 로 넘긴다.
  public func entryTapped(dDayID: UUID) {
    guard let dDay = self.dDays.first(where: { $0.id == dDayID }) else { return }
    self.onDDaySelected(dDay)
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

  /// 디데이 저장 (수정 또는 추가). 같은 id 가 있으면 바꾸고 없으면 넣는다.
  public func dDaySaved(_ dDay: DDay) {
    if let index = self.dDays.firstIndex(where: { $0.id == dDay.id }) {
      self.dDays[index] = dDay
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

  /// 디데이 삭제. 없는 id 면 무시.
  public func dDayDeleted(id: UUID) {
    guard self.dDays.contains(where: { $0.id == id }) else { return }
    self.dDays.removeAll { $0.id == id }
    self.rebuild()
  }

  /// 폴더 목록이 바뀜 (이름·색·아이콘·순서, 지운 폴더의 디데이는 미분류로 보인다).
  public func foldersChanged(_ folders: [DDayFolder]) {
    self.folders = folders
    self.rebuild()
  }

  // MARK: - 내부

  private func showMonth(_ month: CalendarMonth?) {
    guard let month else { return }
    self.month = month
    self.selectedDay = month.contains(self.today) ? self.today : month.firstDay
    self.rebuild()
  }

  private func refreshToday() {
    let day = self.todayProvider()
    guard day != self.today else { return }
    self.today = day
    self.rebuild()
  }

  private func rebuild() {
    self.entriesByDay = CalendarEntryBuilder.entries(
      dDays: self.dDays,
      folders: self.folders,
      month: self.month,
      today: self.today
    )
  }
}
