import AppPreferencesInterface
import Core

/// 달력 위젯 기록 ↔ UserDefaults 값 (순수). 형식은 `[String: Int]` 사전 하나:
/// `year`·`month`(보는 달), `turnedYear`·`turnedMonth`·`turnedDay`(넘긴 날).
/// 읽을 때 사전이 아니거나(`as? [String: Int]` 실패: 문자열·소수 값 포함) 키가 빠졌거나 없는 달·날짜면 nil(→ 이번 달).
/// 더 있는 키는 무시한다.
enum CalendarWidgetMonthCoding {
  static let yearKey = "year"
  static let monthKey = "month"
  static let turnedYearKey = "turnedYear"
  static let turnedMonthKey = "turnedMonth"
  static let turnedDayKey = "turnedDay"

  static func encode(_ record: CalendarWidgetMonthRecord) -> [String: Int] {
    [
      self.yearKey: record.month.year,
      self.monthKey: record.month.month,
      self.turnedYearKey: record.turnedOn.year,
      self.turnedMonthKey: record.turnedOn.month,
      self.turnedDayKey: record.turnedOn.day,
    ]
  }

  static func decode(_ value: Any?) -> CalendarWidgetMonthRecord? {
    guard let dictionary = value as? [String: Int],
          let year = dictionary[self.yearKey],
          let month = dictionary[self.monthKey],
          let turnedYear = dictionary[self.turnedYearKey],
          let turnedMonth = dictionary[self.turnedMonthKey],
          let turnedDay = dictionary[self.turnedDayKey],
          let calendarMonth = CalendarMonth(year: year, month: month),
          let turnedOn = CalendarDay(year: turnedYear, month: turnedMonth, day: turnedDay)
    else {
      return nil
    }
    return CalendarWidgetMonthRecord(month: calendarMonth, turnedOn: turnedOn)
  }
}
