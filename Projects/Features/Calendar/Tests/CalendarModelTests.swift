import AppPreferencesTesting
import Core
import DDayStoreInterface
import Foundation
import Testing
@testable import CalendarFeature

/// 바꿀 수 있는 오늘, 항목 탭·[이 날 추가] 기록, 앱 설정 Fake.
@MainActor
final class CalendarModelHarness {
  /// 모델의 클로저가 잡는 값 (메인 액터 클래스라 Sendable).
  @MainActor
  final class Box {
    var today: CalendarDay
    var selected: [DDay] = []
    var added: [AddCall] = []

    init(today: CalendarDay) {
      self.today = today
    }
  }

  /// [이 날 추가] 콜백 한 번.
  struct AddCall: Equatable {
    let day: CalendarDay
    let folderID: UUID?
  }

  private let box: Box
  let model: CalendarModel
  let preferences: AppPreferencesClientFake

  var today: CalendarDay {
    get { self.box.today }
    set { self.box.today = newValue }
  }

  var selected: [DDay] { self.box.selected }

  var added: [AddCall] { self.box.added }

  init(
    today: CalendarDay = CalendarSample.day(2026, 12, 2),
    dDays: [DDay] = [],
    folders: [DDayFolder] = CalendarSample.folders,
    filter: CalendarFilter = .all,
    showsLunar: Bool = false,
    initialDay: CalendarDay? = nil
  ) {
    let box = Box(today: today)
    let preferences = AppPreferencesClientFake(showsLunarInCalendar: showsLunar)
    self.box = box
    self.preferences = preferences
    self.model = CalendarModel(
      dDays: dDays,
      folders: folders,
      today: { box.today },
      onDDaySelected: { box.selected.append($0) },
      filter: filter,
      preferences: preferences,
      onAddTapped: { day, folderID in box.added.append(AddCall(day: day, folderID: folderID)) },
      initialDay: initialDay
    )
  }

  /// 불변식 C1·C2·C3'·C4·C5.
  func expectInvariants() {
    let model = self.model
    #expect(model.month.contains(model.selectedDay))
    #expect(model.entriesByDay.keys.allSatisfy { model.month.contains($0) })
    #expect(model.entriesByDay == CalendarEntryBuilder.entries(
      dDays: CalendarFilter.dDays(model.dDays, matching: model.filter, folders: model.folders),
      folders: model.folders,
      month: model.month,
      today: model.today
    ))
    if case let .folder(id) = model.filter {
      #expect(model.folders.contains { $0.id == id })
    }
    #expect(model.lunarDays == (model.showsLunar ? CalendarLunar.days(in: model.month) : [:]))
  }
}

@MainActor
struct CalendarModelTests {
  private let christmas = CalendarSample.dDay(
    1,
    CalendarSample.day(2026, 12, 25),
    folderID: CalendarSample.folders[4].id
  )
  private let newYear = CalendarSample.dDay(2, CalendarSample.day(2027, 1, 1), folderID: CalendarSample.folders[1].id)

  // MARK: - init

  @Test("처음에는 오늘의 달·오늘을 고르고 항목은 빌더 결과와 같다")
  func initialState() {
    let harness = CalendarModelHarness(dDays: [self.christmas, self.newYear])
    let model = harness.model
    #expect(model.month == CalendarSample.month(2026, 12))
    #expect(model.selectedDay == CalendarSample.day(2026, 12, 2))
    #expect(model.today == CalendarSample.day(2026, 12, 2))
    #expect(model.entriesByDay.keys.sorted() == [CalendarSample.day(2026, 12, 25)])
    #expect(model.selectedEntries.isEmpty)
    #expect(model.grid == CalendarMonthGrid(month: CalendarSample.month(2026, 12)))
    harness.expectInvariants()
  }

  // MARK: - 달 넘김

  @Test("다음 달: 오늘 없는 달이면 1일을 고르고 그 달 항목을 다시 만든다, 돌아오면 오늘")
  func nextAndPreviousMonth() {
    let harness = CalendarModelHarness(dDays: [self.christmas, self.newYear])
    let model = harness.model
    model.nextMonthTapped()
    #expect(model.month == CalendarSample.month(2027, 1))
    #expect(model.selectedDay == CalendarSample.day(2027, 1, 1))
    #expect(model.selectedEntries.map(\.id) == [self.newYear.id])
    harness.expectInvariants()
    model.previousMonthTapped()
    #expect(model.month == CalendarSample.month(2026, 12))
    #expect(model.selectedDay == CalendarSample.day(2026, 12, 2))
    harness.expectInvariants()
    model.previousMonthTapped()
    #expect(model.month == CalendarSample.month(2026, 11))
    #expect(model.selectedDay == CalendarSample.day(2026, 11, 1))
    harness.expectInvariants()
  }

  @Test("범위 끝(1년 1월 이전·9999년 12월 이후)에서는 무시")
  func monthBounds() {
    let first = CalendarModelHarness(today: CalendarSample.day(1, 1, 15))
    first.model.previousMonthTapped()
    #expect(first.model.month == CalendarSample.month(1, 1))
    #expect(first.model.selectedDay == CalendarSample.day(1, 1, 15))
    let last = CalendarModelHarness(today: CalendarSample.day(9999, 12, 15))
    last.model.nextMonthTapped()
    #expect(last.model.month == CalendarSample.month(9999, 12))
    #expect(last.model.selectedDay == CalendarSample.day(9999, 12, 15))
    last.expectInvariants()
  }

  // MARK: - 오늘 버튼·날짜 고르기

  @Test("오늘 버튼: 다른 달에서 오늘의 달·오늘로 돌아온다")
  func todayButtonReturnsToToday() {
    let harness = CalendarModelHarness(dDays: [self.christmas])
    let model = harness.model
    model.nextMonthTapped()
    model.nextMonthTapped()
    model.todayButtonTapped()
    #expect(model.month == CalendarSample.month(2026, 12))
    #expect(model.selectedDay == CalendarSample.day(2026, 12, 2))
    #expect(model.entriesByDay.keys.sorted() == [CalendarSample.day(2026, 12, 25)])
    harness.expectInvariants()
  }

  @Test("오늘 버튼: 이미 오늘의 달·오늘이면 아무것도 바뀌지 않는다, 같은 달 다른 날이면 오늘만 고른다")
  func todayButtonWhenAlreadyToday() {
    let harness = CalendarModelHarness(dDays: [self.christmas])
    let model = harness.model
    let entries = model.entriesByDay
    model.todayButtonTapped()
    #expect(model.month == CalendarSample.month(2026, 12))
    #expect(model.selectedDay == CalendarSample.day(2026, 12, 2))
    #expect(model.entriesByDay == entries)
    model.daySelected(CalendarSample.day(2026, 12, 25))
    model.todayButtonTapped()
    #expect(model.selectedDay == CalendarSample.day(2026, 12, 2))
    harness.expectInvariants()
  }

  @Test("오늘 버튼 막힘: 오늘을 고른 동안만 막히고, 다른 날·다른 달이면 누를 수 있다")
  func canGoToToday() {
    let harness = CalendarModelHarness()
    let model = harness.model
    #expect(model.canGoToToday == false)
    model.daySelected(CalendarSample.day(2026, 12, 25))
    #expect(model.canGoToToday)
    model.todayButtonTapped()
    #expect(model.canGoToToday == false)
    model.nextMonthTapped()
    #expect(model.canGoToToday)
    model.todayButtonTapped()
    #expect(model.canGoToToday == false)
  }

  @Test("날짜 고르기: 보이는 달의 날짜면 바뀌고 다른 달 날짜면 무시")
  func daySelected() {
    let harness = CalendarModelHarness(dDays: [self.christmas])
    let model = harness.model
    model.daySelected(CalendarSample.day(2026, 12, 25))
    #expect(model.selectedDay == CalendarSample.day(2026, 12, 25))
    #expect(model.selectedEntries.map(\.id) == [self.christmas.id])
    #expect(model.selectedEntries.first?.folder == CalendarSample.folders[4])
    model.daySelected(CalendarSample.day(2027, 1, 1))
    #expect(model.selectedDay == CalendarSample.day(2026, 12, 25))
    #expect(model.month == CalendarSample.month(2026, 12))
    harness.expectInvariants()
  }

  // MARK: - 항목 탭

  @Test("항목 탭: 있는 id 면 콜백 한 번 그 디데이, 없는 id 면 콜백 없음")
  func entryTapped() {
    let harness = CalendarModelHarness(dDays: [self.christmas])
    harness.model.entryTapped(dDayID: self.christmas.id)
    #expect(harness.selected == [self.christmas])
    harness.model.entryTapped(dDayID: CalendarSample.id(999))
    #expect(harness.selected == [self.christmas])
  }

  // MARK: - 오늘 다시 구하기

  @Test("오늘이 바뀌면 today 만 바뀌고 보이는 달·고른 날은 그대로, 같으면 그대로", arguments: [false, true])
  func todayRefresh(viaSceneActive: Bool) {
    let harness = CalendarModelHarness(dDays: [self.christmas])
    let model = harness.model
    model.daySelected(CalendarSample.day(2026, 12, 10))
    let refresh = { viaSceneActive ? model.sceneBecameActive() : model.calendarDayChanged() }
    refresh()
    #expect(model.today == CalendarSample.day(2026, 12, 2))
    harness.today = CalendarSample.day(2027, 1, 3)
    refresh()
    #expect(model.today == CalendarSample.day(2027, 1, 3))
    #expect(model.month == CalendarSample.month(2026, 12))
    #expect(model.selectedDay == CalendarSample.day(2026, 12, 10))
    harness.expectInvariants()
    model.todayButtonTapped()
    #expect(model.month == CalendarSample.month(2027, 1))
    #expect(model.selectedDay == CalendarSample.day(2027, 1, 3))
  }

  // MARK: - 결과 이벤트

  @Test("dDaySaved: 날짜가 바뀐 디데이는 옛 날짜에서 빠지고 새 날짜에 생긴다, 없던 디데이는 더한다")
  func dDaySaved() {
    let harness = CalendarModelHarness(dDays: [self.christmas])
    let model = harness.model
    let moved = CalendarSample.dDay(1, CalendarSample.day(2026, 12, 24), folderID: self.christmas.folderID)
    model.dDaySaved(moved)
    #expect(model.entriesByDay[CalendarSample.day(2026, 12, 25)] == nil)
    #expect(model.entriesByDay[CalendarSample.day(2026, 12, 24)]?.map(\.dDay) == [moved])
    #expect(model.dDays == [moved])
    let added = CalendarSample.dDay(3, CalendarSample.day(2026, 12, 31))
    model.dDaySaved(added)
    #expect(model.dDays.count == 2)
    #expect(model.entriesByDay[CalendarSample.day(2026, 12, 31)]?.map(\.dDay) == [added])
    harness.expectInvariants()
  }

  @Test("dDaySavedAsNew: 원래 id 는 빠지고 새 디데이가 들어간다")
  func dDaySavedAsNew() {
    let harness = CalendarModelHarness(dDays: [self.christmas, self.newYear])
    let model = harness.model
    let replacement = CalendarSample.dDay(5, CalendarSample.day(2026, 12, 20))
    model.dDaySavedAsNew(replacement, replacing: self.christmas.id)
    #expect(Set(model.dDays.map(\.id)) == [self.newYear.id, replacement.id])
    #expect(model.entriesByDay.keys.sorted() == [CalendarSample.day(2026, 12, 20)])
    harness.expectInvariants()
  }

  @Test("dDayDeleted: 빠지고, 없는 id 면 그대로")
  func dDayDeleted() {
    let harness = CalendarModelHarness(dDays: [self.christmas, self.newYear])
    let model = harness.model
    model.dDayDeleted(id: CalendarSample.id(999))
    #expect(model.dDays.count == 2)
    model.dDayDeleted(id: self.christmas.id)
    #expect(model.dDays == [self.newYear])
    #expect(model.entriesByDay.isEmpty)
    harness.expectInvariants()
  }

  @Test("foldersChanged: 항목 폴더가 바뀌고, 지운 폴더의 디데이는 미분류(nil)")
  func foldersChanged() {
    let harness = CalendarModelHarness(dDays: [self.christmas])
    let model = harness.model
    model.daySelected(CalendarSample.day(2026, 12, 25))
    let original = CalendarSample.folders[4]
    let recolored = DDayFolder(id: original.id, name: original.name, color: .mint, icon: original.icon)
    model.foldersChanged(Array(CalendarSample.folders.dropLast()) + [recolored])
    #expect(model.selectedEntries.first?.folder?.color == .mint)
    model.foldersChanged(Array(CalendarSample.folders.dropLast()))
    #expect(model.folders.count == 4)
    #expect(model.selectedEntries.count == 1)
    #expect(model.selectedEntries.first?.folder == nil)
    harness.expectInvariants()
  }
}
