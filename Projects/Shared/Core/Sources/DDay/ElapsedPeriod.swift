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
  private static func adding(months: Int, to day: CalendarDay) -> CalendarDay {
    let index = day.month - 1 + months
    let year = day.year + index / 12
    let month = index % 12 + 1
    return CalendarDay(unchecked: year, month, min(day.day, CalendarDay.numberOfDays(year: year, month: month)))
  }
}
