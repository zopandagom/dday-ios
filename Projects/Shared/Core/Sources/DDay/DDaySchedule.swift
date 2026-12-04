/// 디데이 날짜: 양력 또는 한국 음력.
public enum DDayDate: Hashable, Sendable {
  case solar(CalendarDay)
  case lunar(LunarDate)
}

/// 반복 방식.
public enum RepeatRule: String, Hashable, Sendable, CaseIterable {
  /// 반복 없음
  case none
  /// 매년 같은 날(양력 또는 음력)
  case yearly
}

/// 날짜를 세는 방식.
public enum CountingStyle: String, Hashable, Sendable, CaseIterable {
  /// 남은 날: 목표일 - 오늘 (D-3 → 3, 당일 0, 지나면 음수). 당일을 1일로 세는 옵션은 `DDaySchedule.includesStartDay`.
  case dDay
  /// 지난 날: 오늘 - 시작일 (시작일 당일 0)
  case dPlus
  /// 시작일을 1일로 세기: 오늘 - 시작일 + 1 (시작일 당일 1)
  case dayOne
}

/// 디데이 하나의 날짜 규칙. D-day 계산기와 알림 계획기의 입력이다.
public struct DDaySchedule: Hashable, Sendable {
  public let date: DDayDate
  public let repeatRule: RepeatRule
  public let countingStyle: CountingStyle
  /// D-day 방식에서 디데이 날짜 당일을 1일로 센다(사귄 날처럼). 켜면 100일 단위가 날짜 + 100k − 1 일,
  /// 반복 없는 D-day 가 지난 뒤 카운트가 오늘 − 날짜 + 1 (다음 날이 D+2). N주년·매년 반복 카드·목록 정렬은 그대로.
  /// D-day 방식이 아니면 늘 false (init 이 정규화해 같은 뜻에 두 표현이 없다).
  public let includesStartDay: Bool

  public init(
    date: DDayDate,
    repeatRule: RepeatRule = .none,
    countingStyle: CountingStyle = .dDay,
    includesStartDay: Bool = false
  ) {
    self.date = date
    self.repeatRule = repeatRule
    self.countingStyle = countingStyle
    self.includesStartDay = countingStyle == .dDay && includesStartDay
  }
}
