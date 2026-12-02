/// 디데이 날짜를 생일로 본 오늘 기준 나이. 반복 규칙·세는 방식과 무관하다.
public struct DDayAge: Hashable, Sendable {
  /// 세는 나이: 오늘 연도 − 태어난 연도 + 1 (태어난 날 1살).
  public let countingAge: Int
  /// 만 나이: 연도 차. 올해 생일 (월, 일) 이 아직 안 왔으면 1 을 뺀다.
  /// 2/29 생은 평년에 (2,28) < (2,29) 라 3/1 부터 한 살 더한다 (튜플 비교로 자연히).
  public let fullAge: Int

  /// Preview·테스트용.
  public init(countingAge: Int, fullAge: Int) {
    self.countingAge = countingAge
    self.fullAge = fullAge
  }

  /// 생일이 `today` 보다 뒤면 nil. 같은 날이면 (1, 0).
  public init?(birthday: CalendarDay, today: CalendarDay) {
    guard birthday <= today else { return nil }
    let years = today.year - birthday.year
    self.countingAge = years + 1
    self.fullAge = (today.month, today.day) >= (birthday.month, birthday.day) ? years : years - 1
  }

  /// 양력은 그 날, 음력은 그 음력 날짜 자체의 양력(`DDayCalculator.originalDay(of:)`)을 생일로 본다.
  /// 변환할 수 없거나(표 범위 밖) 오늘보다 뒤면 nil.
  public init?(birthDate: DDayDate, today: CalendarDay) {
    guard let birthday = DDayCalculator.originalDay(of: birthDate) else { return nil }
    self.init(birthday: birthday, today: today)
  }
}
