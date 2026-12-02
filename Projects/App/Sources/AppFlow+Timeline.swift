import DDayStoreInterface
import Foundation

// 기념일 목록 화면 (상세 위 push). 상태는 상세 모델의 `isTimelinePresented` 하나이고 여기서는 읽어 넘기기만 한다.
// 목적지는 `DDayApp` 이 상세 목적지 내용의 `.id(세션 id)` 바깥에 `navigationDestination(item:)` 로 붙인다:
// 알림 탭으로 상세 세션이 바뀌어도 목적지는 남고 item 만 nil 이 되어 목록이 빠진다 (`.id` 안쪽이면 옛 목록이 남았다).
extension AppFlow {
  /// 목록 목적지의 item: 떠 있는 상세 세션이 목록을 띄웠으면 그 세션, 아니면 nil.
  /// 상세가 닫히거나(nil) 새 세션으로 바뀌면(새 모델은 false) 같은 차례에 nil 이 되어 목록이 빠진다.
  var presentedTimeline: DetailSession? {
    guard let detail = self.detail, detail.model.isTimelinePresented else { return nil }
    return detail
  }

  /// 목록 바인딩의 set(nil): 뒤로 가기·스와이프. 그 목록을 띄운 세션이 지금 세션일 때만 모델에 넘긴다.
  /// 실제로 걸러지는 것은 상세가 이미 닫혀(`detail == nil`: 두 단계 pop·상세 닫힘) 넘길 모델이 없는 경우뿐이다.
  /// 다른 디데이로 바꾼 뒤 늦게 온 옛 목록의 set(nil) 은 새 세션 id 를 들고 와 걸러지지 않지만, 새 모델이 이미 false 라 무해하다.
  func timelineDismissed(detailSessionID: UUID) {
    guard let detail = self.detail, detail.id == detailSessionID else { return }
    detail.model.timelineDismissed()
  }

  /// 기념일 보기(목록 체크) 저장 성공: 다음에 상세를 열 때 쓰는 홈·달력의 디데이 값에 체크만 반영한다. 상세 모델은 홈·달력이 가진
  /// 디데이로 새로 만들어서(`presentDetail`), 넘기지 않으면 다시 열 때 옛 체크가 보인다. 받은 DDay 의 다른 필드(제목·스케줄·폴더)는
  /// 체크 쓰기가 행을 읽은 순간 값이라 겹친 편집 저장보다 낡았을 수 있어 넘기지 않는다(`dDaySaved` 로 통째 넣으면 옛 제목이 남는다).
  /// 반대로 홈·달력의 `dDaySaved`(편집 결과)는 가진 체크를 두므로, 늦게 온 편집 결과도 체크를 되돌리지 않는다.
  /// 홈 카드·달력 화면은 체크를 쓰지 않아 보이는 변화는 없다. 알림은 다시 예약하지 않는다(체크는 알림과 무관).
  func timelineFilterSaved(_ dDay: DDay) {
    self.homeModel.timelineFilterSaved(id: dDay.id, filter: dDay.timelineFilter)
    self.calendar?.model.timelineFilterSaved(id: dDay.id, filter: dDay.timelineFilter)
  }
}
