import Core
import DDayStoreInterface
import Foundation
import Testing
@testable import CalendarFeature

struct CalendarFilterTests {
  private let folders = CalendarSample.folders
  private var inFolder: DDay { CalendarSample.dDay(1, CalendarSample.day(2026, 12, 1), folderID: self.folders[0].id) }
  private var otherFolder: DDay {
    CalendarSample.dDay(2, CalendarSample.day(2026, 12, 2), folderID: self.folders[1].id)
  }

  private var noFolder: DDay { CalendarSample.dDay(3, CalendarSample.day(2026, 12, 3)) }
  private var missingFolder: DDay {
    CalendarSample.dDay(4, CalendarSample.day(2026, 12, 4), folderID: CalendarSample.id(999))
  }

  private var all: [DDay] { [self.inFolder, self.otherFolder, self.noFolder, self.missingFolder] }

  @Test("전체는 순서 그대로 모두")
  func allKeepsEverything() {
    #expect(CalendarFilter.dDays(self.all, matching: .all, folders: self.folders) == self.all)
  }

  @Test("폴더는 그 폴더의 디데이만")
  func folderOnly() {
    #expect(CalendarFilter.dDays(self.all, matching: .folder(self.folders[0].id), folders: self.folders) == [
      self.inFolder,
    ])
  }

  @Test("미분류는 폴더 없음과 지금 목록에 없는 폴더를 모두 포함")
  func unfiledIncludesMissingFolders() {
    #expect(CalendarFilter.dDays(self.all, matching: .unfiled, folders: self.folders) == [
      self.noFolder,
      self.missingFolder,
    ])
    // 폴더 목록이 비면 모든 디데이가 미분류다.
    #expect(CalendarFilter.dDays(self.all, matching: .unfiled, folders: []) == self.all)
  }
}
