import Foundation
import SwiftUI
import Testing
@testable import CalendarFeature

struct CalendarHapticsTests {
  private let folderIDs = CalendarSample.folders.map(\.id)

  @Test("같은 값이면 햅틱 없음")
  func sameValue() {
    #expect(CalendarHaptics.filterChanged(from: .all, to: .all, folderIDs: self.folderIDs) == nil)
    let folder = CalendarFilter.folder(self.folderIDs[0])
    #expect(CalendarHaptics.filterChanged(from: folder, to: folder, folderIDs: self.folderIDs) == nil)
  }

  @Test(
    "칩을 골라 바뀌면 선택 햅틱 (전체·폴더·미분류 사이)",
    arguments: [
      (CalendarFilter.all, CalendarFilter.folder(CalendarSample.folders[0].id)),
      (.folder(CalendarSample.folders[0].id), .folder(CalendarSample.folders[1].id)),
      (.folder(CalendarSample.folders[0].id), .unfiled),
      (.unfiled, .all),
      (.all, .unfiled),
      // 지워지지 않은 폴더에서 전체로 고름.
      (.folder(CalendarSample.folders[0].id), .all),
    ]
  )
  func chipSelected(old: CalendarFilter, new: CalendarFilter) {
    #expect(CalendarHaptics.filterChanged(from: old, to: new, folderIDs: self.folderIDs) == .selection)
  }

  @Test("고른 폴더가 지워져 전체로 간 것은 햅틱 없음")
  func folderDeleted() {
    let deleted = CalendarFilter.folder(CalendarSample.id(999))
    #expect(CalendarHaptics.filterChanged(from: deleted, to: .all, folderIDs: self.folderIDs) == nil)
  }
}
