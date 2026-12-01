/// 시작일부터 지난 기간을 년·개월·일로 나눈 값 ("1년 2개월 3일").
/// 달 더하기는 매년 반복 규칙처럼 그 달에 없는 날을 그 달 마지막 날로 맞춘다 (1/31 + 1개월 = 2/28·29).
public struct ElapsedPeriod: Hashable, Sendable {
  public let years: Int
  public let months: Int
  public let days: Int

  public init(years: Int, months: Int, days: Int) {
    self.years = years
    self.months = months
    self.days = days
  }

  /// `start` 에서 `end` 까지. `end` 가 `start` 보다 앞이면 `nil`.
  /// 개월 수는 `start` 에 더해도 `end` 를 넘지 않는 가장 큰 값이고, 남은 날이 일이다.
  public init?(from start: CalendarDay, to end: CalendarDay) {
    guard start <= end else { return nil }
    var totalMonths = (end.year - start.year) * 12 + (end.month - start.month)
    var anchor = Self.adding(months: totalMonths, to: start)
    if anchor > end {
      totalMonths -= 1
      anchor = Self.adding(months: totalMonths, to: start)
    }
    self.init(years: totalMonths / 12, months: totalMonths % 12, days: end.days(from: anchor))
  }

  /// `months` ≥ 0 개월 뒤 같은 날 (없으면 그 달 마지막 날). 호출하는 쪽이 `end` 이하 범위만 넘겨 연도가 넘치지 않는다.
  static func adding(months: Int, to day: CalendarDay) -> CalendarDay {
    let index = day.month - 1 + months
    let year = day.year + index / 12
    let month = index % 12 + 1
    return CalendarDay(unchecked: year, month, min(day.day, CalendarDay.numberOfDays(year: year, month: month)))
  }
}

public extension DDayCalculator {
  /// 디데이 처음 날짜부터 `today` 까지 지난 기간. 시작일을 구할 수 없거나 `today` 가 시작일보다 앞이면 nil.
  /// - 양력: `ElapsedPeriod(from: 시작일, to: today)`.
  /// - 음력: 년은 `today` 까지 온 음력 N주년 수(`occurrence(of:inYear:)`, N주년 알림과 같은 날짜)이고,
  ///   개월·일은 마지막 음력 주년(없으면 시작일)의 양력 날짜부터 양력으로 센다. 음력 한 해가 양력 1년보다 길면
  ///   다음 주년 전까지 12개월이 될 수 있다 ("12개월 5일", 년으로 올리지 않는다).
  ///   다음 주년을 음력 표로 구할 수 없으면(표 범위 밖) 양력과 같이 센다.
  static func elapsedPeriod(since date: DDayDate, today: CalendarDay) -> ElapsedPeriod? {
    guard let start = self.originalDay(of: date), start <= today else { return nil }
    guard case let .lunar(lunar) = date else { return ElapsedPeriod(from: start, to: today) }
    var years = 0
    var anchor = start
    while true {
      // 시작일을 구할 수 있으면 음력 연도는 표 범위(2050년까지) 안이라 더해도 넘치지 않는다.
      guard let next = self.occurrence(of: date, inYear: lunar.year + years + 1) else {
        return ElapsedPeriod(from: start, to: today)
      }
      guard next <= today else { break }
      years += 1
      anchor = next
    }
    guard let rest = ElapsedPeriod(from: anchor, to: today) else { return nil }
    return ElapsedPeriod(years: years, months: rest.years * 12 + rest.months, days: rest.days)
  }
}
