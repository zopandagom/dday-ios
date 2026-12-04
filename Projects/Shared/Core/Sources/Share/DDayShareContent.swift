/// 공유 링크에 담는 디데이 내용 (docs/PRODUCT.md §2 "디데이 공유 링크"). 제목·날짜(양력·음력, 윤달)·반복·세는 방식
/// (D-day 당일 포함 옵션 포함)뿐이고
/// 사진·폴더·알림 설정·표시 설정은 담지 않는다. 만들 때 검증하지 않는다: 링크를 만들고 읽는 `DDayShareLink` 가 검증한다
/// (읽은 결과의 제목은 앞뒤 공백을 정리한 1~200자, 날짜는 앱이 고를 수 있는 날짜).
public struct DDayShareContent: Hashable, Sendable {
  public let title: String
  public let schedule: DDaySchedule

  public init(title: String, schedule: DDaySchedule) {
    self.title = title
    self.schedule = schedule
  }
}

/// 받은 링크를 읽은 결과.
public enum DDayShareLinkResult: Hashable, Sendable {
  /// 읽은 디데이 내용.
  case valid(DDayShareContent)
  /// 형식이 틀렸거나 없는 날짜·앱이 고를 수 없는 날짜: 링크 전체를 거절한다.
  case invalid
  /// 형식 버전(`v`)이 앱이 아는 것보다 크다: 거절과 구분해 "앱 업데이트 필요"로 안내한다.
  case newerVersion
}
