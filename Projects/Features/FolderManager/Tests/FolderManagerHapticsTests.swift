import Foundation
import SwiftUI
import Testing
@testable import FolderManagerFeature

struct FolderManagerHapticsTests {
  @Test("폴더 삭제가 실패 알림 없이 끝나면 충격 햅틱")
  func deleteSuccess() {
    let feedback = FolderManagerHaptics.managerPhaseChanged(from: .deleting(UUID()), to: .idle, isAlertPresented: false)
    #expect(feedback == .impact(weight: .medium))
  }

  @Test("삭제 실패(알림창)·순서 저장·시작에는 단계 햅틱이 없다")
  func managerNoFeedback() {
    #expect(FolderManagerHaptics.managerPhaseChanged(from: .deleting(UUID()), to: .idle, isAlertPresented: true) == nil)
    #expect(FolderManagerHaptics.managerPhaseChanged(from: .moving, to: .idle, isAlertPresented: false) == nil)
    #expect(FolderManagerHaptics
      .managerPhaseChanged(from: .idle, to: .deleting(UUID()), isAlertPresented: false) == nil)
  }

  @Test("폼 저장 성공만 성공 햅틱")
  func form() {
    #expect(FolderManagerHaptics.formPhaseChanged(from: .saving, to: .finished) == .success)
    #expect(FolderManagerHaptics.formPhaseChanged(from: .saving, to: .editing) == nil)
    #expect(FolderManagerHaptics.formPhaseChanged(from: .editing, to: .saving) == nil)
  }

  @Test("실패 알림창이 뜰 때만 오류 햅틱")
  func alerts() {
    #expect(FolderManagerHaptics.alertPresented(true) == .error)
    #expect(FolderManagerHaptics.alertPresented(false) == nil)
  }
}
