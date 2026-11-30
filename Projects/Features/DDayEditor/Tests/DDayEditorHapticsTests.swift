import SwiftUI
import Testing
@testable import DDayEditorFeature

struct DDayEditorHapticsTests {
  @Test("저장 성공은 성공, 삭제 성공은 충격 햅틱")
  func successes() {
    #expect(DDayEditorHaptics.phaseChanged(from: .saving, to: .finished) == .success)
    #expect(DDayEditorHaptics.phaseChanged(from: .deleting, to: .finished) == .impact(weight: .medium))
  }

  @Test(
    "취소·실패·시작에는 단계 햅틱이 없다",
    arguments: [
      (DDayEditorModel.Phase.editing, DDayEditorModel.Phase.finished),
      (.saving, .editing),
      (.deleting, .editing),
      (.editing, .saving),
      (.editing, .deleting),
    ]
  )
  func noFeedback(old: DDayEditorModel.Phase, new: DDayEditorModel.Phase) {
    #expect(DDayEditorHaptics.phaseChanged(from: old, to: new) == nil)
  }

  @Test("실패 알림창은 오류, 원래 디데이가 없다는 물음은 경고")
  func alerts() {
    #expect(DDayEditorHaptics.alertChanged(isPresented: true, alert: .saveFailed) == .error)
    #expect(DDayEditorHaptics.alertChanged(isPresented: true, alert: .deleteFailed) == .error)
    #expect(DDayEditorHaptics.alertChanged(isPresented: true, alert: .notFoundOnSave) == .warning)
    #expect(DDayEditorHaptics.alertChanged(isPresented: true, alert: nil) == nil)
  }

  @Test("알림창이 닫힐 때는 햅틱이 없다")
  func alertDismissed() {
    #expect(DDayEditorHaptics.alertChanged(isPresented: false, alert: .saveFailed) == nil)
    #expect(DDayEditorHaptics.alertChanged(isPresented: false, alert: nil) == nil)
  }
}
