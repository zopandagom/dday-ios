import Core
import Testing
@testable import CalendarFeature

@MainActor
struct CalendarModelAddTests {
  @Test(
    "canAddOnSelectedDay 는 편집기 범위(1900-01-31 ~ 2050-12-31) 안에서만",
    arguments: [
      (CalendarSample.day(1900, 1, 30), false),
      (CalendarSample.day(1900, 1, 31), true),
      (CalendarSample.day(2050, 12, 31), true),
      (CalendarSample.day(2051, 1, 1), false),
    ]
  )
  func canAddBounds(day: CalendarDay, expected: Bool) {
    let harness = CalendarModelHarness(today: day)
    #expect(harness.model.canAddOnSelectedDay == expected)
    harness.model.addOnDayTapped()
    #expect(harness.added == (expected ? [.init(day: day, folderID: nil)] : []))
  }

  @Test("addOnDayTapped: 고른 날을 넘기고, 지난 날짜도 된다")
  func addPassedDay() {
    let harness = CalendarModelHarness()
    harness.model.previousMonthTapped()
    harness.model.daySelected(CalendarSample.day(2026, 11, 20))
    harness.model.addOnDayTapped()
    #expect(harness.added == [.init(day: CalendarSample.day(2026, 11, 20), folderID: nil)])
  }

  @Test("기본 폴더: 폴더 필터면 그 id, 전체·미분류면 nil")
  func defaultFolder() {
    let folderID = CalendarSample.folders[2].id
    let harness = CalendarModelHarness(filter: .folder(folderID))
    let model = harness.model
    model.addOnDayTapped()
    model.filterSelected(.unfiled)
    model.addOnDayTapped()
    model.filterSelected(.all)
    model.addOnDayTapped()
    let today = CalendarSample.day(2026, 12, 2)
    #expect(harness.added == [
      .init(day: today, folderID: folderID),
      .init(day: today, folderID: nil),
      .init(day: today, folderID: nil),
    ])
  }
}
