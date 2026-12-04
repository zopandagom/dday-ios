import AppPreferencesInterface
import Core
import Testing
@testable import AppPreferencesImpl

struct CalendarWidgetMonthCodingTests {
  let valid: [String: Int] = ["year": 2027, "month": 1, "turnedYear": 2026, "turnedMonth": 12, "turnedDay": 4]

  @Test("encode → decode 는 같은 기록")
  func roundTrip() throws {
    let record = try CalendarWidgetMonthRecord(
      month: #require(CalendarMonth(year: 2027, month: 1)),
      turnedOn: #require(CalendarDay(year: 2026, month: 12, day: 4))
    )
    #expect(CalendarWidgetMonthCoding.encode(record) == self.valid)
    #expect(CalendarWidgetMonthCoding.decode(CalendarWidgetMonthCoding.encode(record)) == record)
  }

  @Test("키 빠짐은 nil", arguments: ["year", "month", "turnedYear", "turnedMonth", "turnedDay"])
  func missingKey(key: String) {
    var value = self.valid
    value[key] = nil
    #expect(CalendarWidgetMonthCoding.decode(value) == nil)
  }

  @Test("문자열·소수 값이 섞인 사전은 nil")
  func wrongValueType() {
    var string: [String: Any] = self.valid
    string["month"] = "1"
    #expect(CalendarWidgetMonthCoding.decode(string) == nil)
    var fraction: [String: Any] = self.valid
    fraction["year"] = 2.5
    #expect(CalendarWidgetMonthCoding.decode(fraction) == nil)
  }

  @Test("13월·없는 넘긴 날(2026-02-30)은 nil")
  func invalidDate() {
    var month = self.valid
    month["month"] = 13
    #expect(CalendarWidgetMonthCoding.decode(month) == nil)
    var day = self.valid
    day["turnedMonth"] = 2
    day["turnedDay"] = 30
    #expect(CalendarWidgetMonthCoding.decode(day) == nil)
  }

  @Test("nil·다른 타입은 nil")
  func otherTypes() {
    #expect(CalendarWidgetMonthCoding.decode(nil) == nil)
    #expect(CalendarWidgetMonthCoding.decode(true) == nil)
    #expect(CalendarWidgetMonthCoding.decode("2027-01") == nil)
    #expect(CalendarWidgetMonthCoding.decode([2027, 1]) == nil)
  }

  @Test("더 있는 키는 무시한다")
  func extraKeys() {
    var value = self.valid
    value["extra"] = 99
    #expect(CalendarWidgetMonthCoding.decode(value)?.month == CalendarMonth(year: 2027, month: 1))
    #expect(CalendarWidgetMonthCoding.decode(value)?.turnedOn == CalendarDay(year: 2026, month: 12, day: 4))
  }
}
