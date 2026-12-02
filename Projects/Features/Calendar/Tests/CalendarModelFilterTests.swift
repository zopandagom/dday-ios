import Core
import DDayStoreInterface
import Foundation
import Testing
@testable import CalendarFeature

@MainActor
struct CalendarModelFilterTests {
  private let birthdayFolder = CalendarSample.folders[0]
  private let familyFolder = CalendarSample.folders[1]
  private var birthday: DDay {
    CalendarSample.dDay(1, CalendarSample.day(2026, 12, 10), folderID: self.birthdayFolder.id)
  }

  private var family: DDay {
    CalendarSample.dDay(2, CalendarSample.day(2026, 12, 10), folderID: self.familyFolder.id)
  }

  private var unfiled: DDay { CalendarSample.dDay(3, CalendarSample.day(2026, 12, 20)) }
  private var missing: DDay {
    CalendarSample.dDay(4, CalendarSample.day(2026, 12, 21), folderID: CalendarSample.id(999))
  }

  private var dDays: [DDay] { [self.birthday, self.family, self.unfiled, self.missing] }

  @Test("init 폴더 필터: 그 폴더 항목만 점·목록에 보인다")
  func initWithFolder() {
    let harness = CalendarModelHarness(dDays: self.dDays, filter: .folder(self.birthdayFolder.id))
    let model = harness.model
    #expect(model.filter == .folder(self.birthdayFolder.id))
    #expect(model.entriesByDay.keys.sorted() == [CalendarSample.day(2026, 12, 10)])
    model.daySelected(CalendarSample.day(2026, 12, 10))
    #expect(model.selectedEntries.map(\.id) == [self.birthday.id])
    harness.expectInvariants()
  }

  @Test("init 폴더 필터인데 없는 폴더면 전체로 시작한다")
  func initWithMissingFolder() {
    let harness = CalendarModelHarness(dDays: self.dDays, filter: .folder(CalendarSample.id(999)))
    #expect(harness.model.filter == .all)
    #expect(harness.model.entriesByDay.count == 3)
    harness.expectInvariants()
  }

  @Test("미분류는 폴더 없음과 지금 없는 폴더를 가리키는 디데이를 모두 보인다")
  func unfiledFilter() {
    let harness = CalendarModelHarness(dDays: self.dDays, filter: .unfiled)
    #expect(harness.model.entriesByDay.keys.sorted() == [
      CalendarSample.day(2026, 12, 20),
      CalendarSample.day(2026, 12, 21),
    ])
    harness.expectInvariants()
  }

  @Test("filterSelected: 바뀌면 다시 만들고 보이는 달·고른 날·음력은 그대로")
  func filterSelectedRebuilds() {
    let harness = CalendarModelHarness(dDays: self.dDays, showsLunar: true)
    let model = harness.model
    model.nextMonthTapped()
    model.previousMonthTapped()
    model.daySelected(CalendarSample.day(2026, 12, 10))
    let lunarDays = model.lunarDays
    model.filterSelected(.folder(self.familyFolder.id))
    #expect(model.filter == .folder(self.familyFolder.id))
    #expect(model.month == CalendarSample.month(2026, 12))
    #expect(model.selectedDay == CalendarSample.day(2026, 12, 10))
    #expect(model.selectedEntries.map(\.id) == [self.family.id])
    #expect(model.lunarDays == lunarDays)
    harness.expectInvariants()
    model.filterSelected(.all)
    #expect(model.selectedEntries.map(\.id) == [self.birthday.id, self.family.id])
    harness.expectInvariants()
  }

  @Test("filterSelected: 같은 값·없는 폴더는 무시")
  func filterSelectedIgnored() {
    let harness = CalendarModelHarness(dDays: self.dDays, filter: .unfiled)
    let model = harness.model
    model.filterSelected(.unfiled)
    #expect(model.filter == .unfiled)
    model.filterSelected(.folder(CalendarSample.id(999)))
    #expect(model.filter == .unfiled)
    harness.expectInvariants()
  }

  @Test("foldersChanged: 고른 폴더가 지워지면 전체로, 다른 폴더가 지워지면 그대로")
  func foldersChangedResetsDeletedFilter() {
    let harness = CalendarModelHarness(dDays: self.dDays, filter: .folder(self.birthdayFolder.id))
    let model = harness.model
    model.foldersChanged(CalendarSample.folders.filter { $0.id != self.familyFolder.id })
    #expect(model.filter == .folder(self.birthdayFolder.id))
    harness.expectInvariants()
    model.foldersChanged(CalendarSample.folders.filter { $0.id != self.birthdayFolder.id })
    #expect(model.filter == .all)
    #expect(model.entriesByDay.count == 3)
    harness.expectInvariants()
  }

  @Test("foldersChanged: 미분류 필터면 지운 폴더의 디데이가 같은 차례에 들어온다")
  func foldersChangedUnfiledGainsDeletedFolder() {
    let harness = CalendarModelHarness(dDays: self.dDays, filter: .unfiled)
    let model = harness.model
    model.foldersChanged(CalendarSample.folders.filter { $0.id != self.birthdayFolder.id })
    #expect(model.filter == .unfiled)
    model.daySelected(CalendarSample.day(2026, 12, 10))
    #expect(model.selectedEntries.map(\.id) == [self.birthday.id])
    harness.expectInvariants()
  }

  @Test("필터 중 dDaySaved 로 폴더가 바뀐 디데이는 같은 차례에 빠지고 들어온다")
  func dDaySavedMovesAcrossFilter() {
    let harness = CalendarModelHarness(dDays: self.dDays, filter: .folder(self.birthdayFolder.id))
    let model = harness.model
    model.daySelected(CalendarSample.day(2026, 12, 10))
    let movedOut = CalendarSample.dDay(1, CalendarSample.day(2026, 12, 10), folderID: self.familyFolder.id)
    model.dDaySaved(movedOut)
    #expect(model.selectedEntries.isEmpty)
    harness.expectInvariants()
    let movedIn = CalendarSample.dDay(2, CalendarSample.day(2026, 12, 10), folderID: self.birthdayFolder.id)
    model.dDaySaved(movedIn)
    #expect(model.selectedEntries.map(\.id) == [movedIn.id])
    harness.expectInvariants()
  }
}
