import Foundation
import HomeFeature
import ReminderFeature

// 알림 탭 판단. `AppFlow` 가 길어져(file_length) 상태·전이 코드와 나눠 둔다 (흐름 설명은 `AppFlow` 머리 주석 "알림 탭").
extension AppFlow {
  /// 알림 탭 (`reminderModel` 의 `onNotificationOpened`).
  func notificationOpened(_ id: UUID) {
    self.applyOpen(id)
  }

  /// 알림 탭한 디데이를 `ReminderOpenDecision` 의 판단대로 보인다. 새 탭은 앞 보류를 덮는다 (무시된 탭도 지운다).
  private func applyOpen(_ id: UUID) {
    self.pendingOpenChanged(nil)
    let decision = ReminderOpenDecision.decide(
      // 첫 실행 안내(홈 위 덮개)도 시트와 같이 넘긴다: 안내 중 탭은 보류하지 않고 무시한다.
      isSheetPresented: self.editor != nil || self.folderManager != nil || self.isInfoPresented
        || self.onboarding != nil,
      home: self.homeState,
      dDay: self.homeModel.dDay(id: id),
      presentedDetailDDayID: self.detail?.model.dDay.id
    )
    switch decision {
    case .ignore, .keep:
      break
    case .hold:
      self.pendingOpenChanged(id)
    case .closeDetail:
      // `detail` 은 AppFlow.swift 안에서만 바꾸므로 같은 동작(떠 있으면 nil)인 닫힘 처리를 부른다.
      self.detailDismissed()
    case let .replaceDetail(dDay), let .pushDetail(dDay):
      self.presentDetail(dDay)
    }
  }

  /// 홈 불러오기가 끝남 (`homeModel` 의 `onLoadFinished`): 보류한 알림 탭이 있으면 성공일 때 다시 판단하고, 실패면 버린다.
  func homeLoadFinished(succeeded: Bool) {
    guard let id = self.pendingOpenedDDayID else { return }
    self.pendingOpenChanged(nil)
    if succeeded {
      self.applyOpen(id)
    }
  }

  /// 판단에 넘길 홈 불러오기 상태.
  private var homeState: ReminderOpenDecision.HomeState {
    switch self.homeModel.content {
    case .loading: .loading
    case .loadFailed: .loadFailed
    case .loaded: .loaded
    }
  }
}
