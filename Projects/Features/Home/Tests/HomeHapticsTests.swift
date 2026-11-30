import Foundation
import SwiftUI
import Testing
@testable import HomeFeature

struct HomeHapticsTests {
  private let folderID = UUID()
  private let otherID = UUID()

  @Test("칩을 골라 필터가 바뀌면 선택 햅틱")
  func userSelection() {
    let ids = [self.folderID, self.otherID]
    #expect(HomeHaptics.filterChanged(from: .all, to: .folder(self.folderID), folderIDs: ids) == .selection)
    #expect(HomeHaptics.filterChanged(from: .folder(self.folderID), to: .folder(self.otherID), folderIDs: ids)
      == .selection)
    #expect(HomeHaptics.filterChanged(from: .folder(self.folderID), to: .all, folderIDs: ids) == .selection)
    #expect(HomeHaptics.filterChanged(from: .all, to: .unfiled, folderIDs: ids) == .selection)
  }

  @Test("고른 폴더가 지워져 전체로 돌아가면 햅틱이 없다")
  func removedFolderFallback() {
    #expect(HomeHaptics.filterChanged(from: .folder(self.folderID), to: .all, folderIDs: [self.otherID]) == nil)
  }

  @Test("필터가 그대로면 햅틱이 없다")
  func unchanged() {
    #expect(HomeHaptics.filterChanged(from: .all, to: .all, folderIDs: []) == nil)
  }

  @Test("삭제 실패 알림창이 뜰 때만 오류 햅틱")
  func deleteFailed() {
    #expect(HomeHaptics.deleteFailedAlertChanged(isPresented: true) == .error)
    #expect(HomeHaptics.deleteFailedAlertChanged(isPresented: false) == nil)
  }
}
