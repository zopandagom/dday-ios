/// 기념일 목록 화면에서 보일 기념일 종류 (디데이마다 저장). 디데이 날짜(처음 날짜) 행과 오늘 행은 이 값과 상관없이 늘 보인다.
public struct DDayTimelineFilter: Hashable, Sendable {
  /// 100일 단위 행.
  public var showsHundredDays: Bool
  /// 연 단위 행 (N주년). 매년 반복 D-day 의 해마다 오는 목표일도 N주년으로 여기에 든다.
  public var showsAnniversaries: Bool

  public init(showsHundredDays: Bool = true, showsAnniversaries: Bool = true) {
    self.showsHundredDays = showsHundredDays
    self.showsAnniversaries = showsAnniversaries
  }

  /// 둘 다 켜짐 (기존·새 디데이의 기본값).
  public static let all = DDayTimelineFilter()
}
