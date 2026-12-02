public extension DDayEditorModel {
  // MARK: - 알림 권한 안내

  // 상태를 바꾸지 않고 App 에 알리기만 하므로 `DDayEditorModel.swift` 밖에 둔다.
  /// 거부 안내의 [설정 열기]. 거부 상태일 때만 App 에 알린다. 저장·삭제 중에도 받는다 (설정 앱으로 가도 저장은 끝까지 돈다).
  /// 끝난 뒤에는 무시한다.
  func notificationSettingsButtonTapped() {
    guard self.phase != .finished, self.isNotificationDenied else { return }
    self.onNotificationSettingsTapped()
  }
}
