import CalendarFeature
import Core
import Foundation
import HomeFeature

// 위젯 탭 (docs/PRODUCT.md §2 "위젯"). `AppFlow` 가 길어져(file_length) 나눠 둔다 (흐름 설명은 `AppFlow` 머리 주석 "위젯 탭").
//
// - App 루트 `onOpenURL` 이 Core `DDayWidgetLink.read` 로 읽은 목적지만 여기로 온다 (위젯 주소가 아니면 공유 링크 길로 간다).
// - 디데이 위젯(`.dDay`): 알림 탭과 같은 `openDDayFromOutside`(`ReminderOpenDecision`). 없는 디데이면 떠 있는 상세를 닫는다.
// - 달력 위젯 날짜 칸(`.calendarDay`): Feature 의 순수 값 `CalendarOpenDecision` 대로 화면 상태만 바꾼다.
//   상세를 닫는 경우(`closeDetail*`)는 `detailDismissed()` 뒤 같은 차례에 고르기·열기를 한다 (화면 스택은 늘 [홈, 달력]).
// - 홈 불러오는 중이면 알림 탭과 같은 보류 슬롯(`pendingExternalOpen`)에 종류와 함께 둔다. 새 외부 열기가 종류와 무관하게
//   앞 보류를 덮고(무시된 열기도 지운다), 홈 불러오기가 끝나면 `homeLoadFinished` 가 성공일 때 종류대로 다시 판단한다.
extension AppFlow {
  /// 홈이 불러오는 중에 받아 보류한 외부 열기 하나 (알림 탭·디데이 위젯 탭·달력 위젯 날짜 칸 탭).
  enum ExternalOpen: Equatable {
    /// 그 디데이 상세 (알림 탭·디데이 위젯 탭).
    case dDay(UUID)
    /// 앱 달력의 그 날 (달력 위젯 날짜 칸 탭).
    case calendarDay(CalendarDay)
  }

  /// 위젯 탭으로 받은 목적지 (App 루트 `onOpenURL`).
  func widgetLinkOpened(_ destination: DDayWidgetLink.Destination) {
    switch destination {
    case let .dDay(id):
      self.openDDayFromOutside(id)
    case let .calendarDay(day):
      self.openCalendarDayFromOutside(day)
    }
  }

  /// 달력의 그 날을 `CalendarOpenDecision` 의 판단대로 보인다. 새 열기는 앞 보류를 덮는다 (무시된 열기도 지운다).
  /// 보류한 열기를 다시 판단할 때(`homeLoadFinished`)도 부른다.
  func openCalendarDayFromOutside(_ day: CalendarDay) {
    self.pendingOpenChanged(nil)
    let decision = CalendarOpenDecision.decide(
      isSheetPresented: self.isSheetPresentedForExternalOpen,
      home: self.calendarHomeState,
      isCalendarPresented: self.calendar != nil,
      isDetailPresented: self.detail != nil
    )
    switch decision {
    case .ignore:
      break
    case .hold:
      self.pendingOpenChanged(.calendarDay(day))
    case .select:
      self.calendar?.model.dayRequested(day)
    case .closeDetailAndSelect:
      // `detail` 은 AppFlow.swift 안에서만 바꾸므로 같은 동작(떠 있으면 nil)인 닫힘 처리를 부른다.
      self.detailDismissed()
      self.calendar?.model.dayRequested(day)
    case .present:
      self.openCalendar(initialDay: day)
    case .closeDetailAndPresent:
      self.detailDismissed()
      self.openCalendar(initialDay: day)
    }
  }

  /// 달력 열기 판단에 넘길 홈 불러오기 상태.
  private var calendarHomeState: CalendarOpenDecision.HomeState {
    switch self.homeModel.content {
    case .loading: .loading
    case .loadFailed: .loadFailed
    case .loaded: .loaded
    }
  }
}
