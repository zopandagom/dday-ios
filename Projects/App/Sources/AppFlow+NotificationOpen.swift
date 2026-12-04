import CalendarFeature
import DDayEditorFeature
import DDayStoreInterface
import Foundation
import HomeFeature
import LocalNotificationInterface
import OnboardingFeature
import ReminderFeature

// 알림 탭 판단(디데이 위젯 탭도 같이 쓴다)·외부 열기 보류 처리·알림 다시 예약(편집 밖 삭제 결과 전달 포함)·권한 바뀜 전달.
// `AppFlow` 가 길어져(file_length) 상태·전이 코드와 나눠 둔다 (흐름 설명은 `AppFlow` 머리 주석 "알림 탭"·"위젯 탭"·"알림").
extension AppFlow {
  /// 디데이가 바뀜: 알림을 다시 예약한다. 결과는 기다리지 않는다 (겹친 요청은 `reminderModel` 이 한 번 더로 모은다).
  func rescheduleReminders(requestAuthorizationIfNeeded: Bool) {
    let reminderModel = self.reminderModel
    Task { await reminderModel.dDaysChanged(requestAuthorizationIfNeeded: requestAuthorizationIfNeeded) }
  }

  /// 카드 탭·달력 항목 탭: 상세를 연다. 이미 떠 있으면(두 번 탭·push 중 탭) 무시한다 (알림·위젯 탭은 바꾼다, `openDDayFromOutside`).
  /// `AppFlow.swift` 가 길어져(file_length) 여기 둔다.
  func openDetail(_ dDay: DDay) {
    guard self.detail == nil else { return }
    self.presentDetail(dDay)
  }

  /// 홈 스와이프 삭제 성공 (`.notFound` 포함): 달력에도 넘기고 알림을 다시 예약한다.
  func homeDDayDeleted(_ id: UUID) {
    self.calendar?.model.dDayDeleted(id: id)
    self.rescheduleReminders(requestAuthorizationIfNeeded: false)
  }

  /// 폴더와 함께 지운 디데이: 홈·상세·달력에 넘기고, 상세가 지금 보는 디데이면 상세를 닫은 뒤 알림을 다시 예약한다
  /// (함께 지운 수만큼 불려도 `reminderModel` 이 겹친 요청을 모아 최대 두 회차).
  func folderDDayDeleted(id: UUID) {
    self.homeModel.dDayDeleted(id: id)
    self.detail?.model.dDayDeleted(id: id)
    self.calendar?.model.dDayDeleted(id: id)
    if self.detail?.model.isRemoved == true {
      // `detail` 은 AppFlow.swift 안에서만 바꾸므로 같은 동작(떠 있으면 nil)인 닫힘 처리를 부른다.
      self.detailDismissed()
    }
    self.rescheduleReminders(requestAuthorizationIfNeeded: false)
  }

  /// 읽은 알림 권한이 바뀜 (`reminderModel` 의 `onAuthorizationChanged`): 떠 있는 편집 모델에 거부 여부를,
  /// 떠 있는 첫 실행 안내에 상태를 넘긴다(③장 버튼 모양). 둘 다 없으면 아무것도 하지 않는다
  /// (편집은 다음에 열 때 `reminderModel.authorization` 을 읽는다). 끌어내려 닫는 중인 편집 모델은 `phase == .finished` 라 무시한다.
  func notificationAuthorizationChanged(_ status: NotificationAuthorization) {
    self.editor?.model.notificationAuthorizationChanged(isDenied: status == .denied)
    self.onboarding?.model.notificationAuthorizationChanged(status)
  }

  /// 알림 탭 (`reminderModel` 의 `onNotificationOpened`).
  func notificationOpened(_ id: UUID) {
    self.openDDayFromOutside(id)
  }

  /// 밖에서 연 디데이(알림 탭·디데이 위젯 탭)를 `ReminderOpenDecision` 의 판단대로 보인다.
  /// 새 외부 열기는 종류와 무관하게 앞 보류를 덮는다 (무시된 열기도 지운다).
  func openDDayFromOutside(_ id: UUID) {
    self.pendingOpenChanged(nil)
    let decision = ReminderOpenDecision.decide(
      isSheetPresented: self.isSheetPresentedForExternalOpen,
      home: self.homeState,
      dDay: self.homeModel.dDay(id: id),
      presentedDetailDDayID: self.detail?.model.dDay.id
    )
    switch decision {
    case .ignore, .keep:
      break
    case .hold:
      self.pendingOpenChanged(.dDay(id))
    case .closeDetail:
      // `detail` 은 AppFlow.swift 안에서만 바꾸므로 같은 동작(떠 있으면 nil)인 닫힘 처리를 부른다.
      self.detailDismissed()
    case let .replaceDetail(dDay), let .pushDetail(dDay):
      self.presentDetail(dDay)
    }
  }

  /// 홈 불러오기가 끝남 (`homeModel` 의 `onLoadFinished`): 보류한 외부 열기(알림·위젯 탭)가 있으면 성공일 때 그 종류대로
  /// 다시 판단하고, 실패면 버린다. 보류한 공유 링크도 그 뒤 처리한다 (성공·실패·보류 없음 모두, `drainShareLink`).
  func homeLoadFinished(succeeded: Bool) {
    defer { self.drainShareLink() }
    guard let open = self.pendingExternalOpen else { return }
    self.pendingOpenChanged(nil)
    guard succeeded else { return }
    switch open {
    case let .dDay(id):
      self.openDDayFromOutside(id)
    case let .calendarDay(day):
      self.openCalendarDayFromOutside(day)
    }
  }

  /// 외부 열기 판단에 공통으로 넘길 "시트로 보는 것" (`ReminderOpenDecision`·`CalendarOpenDecision` 이 같은 집합을 쓴다).
  /// 첫 실행 안내(홈 위 덮개)도 시트와 같이 넘긴다: 안내 중 열기는 보류하지 않고 무시한다.
  /// 상세 공유 시트도 시트로 본다: 떠 있는 동안 상세를 바꾸거나 닫으면 버려진 View 의 공유 시트가 남는다.
  var isSheetPresentedForExternalOpen: Bool {
    self.editor != nil || self.folderManager != nil || self.isInfoPresented
      || self.onboarding != nil || self.detail?.model.isSharePresented == true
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
