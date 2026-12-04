import Core
import Foundation
import Testing
@testable import WidgetFeature

struct DDayWidgetScheduleTests {
  /// 그 시간대에서 연·월·일·시·분.
  func parts(_ date: Date, _ timeZone: TimeZone) -> DateComponents {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = timeZone
    return calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
  }

  @Test("8개: 첫 항목은 지금, 나머지는 다음 7번의 자정이고 날짜가 하루씩 이어진다 (서울)")
  func seoul() {
    let timeZone = WidgetSample.seoul
    let now = WidgetSample.date(2026, 12, 4, hour: 15, in: timeZone)
    let entries = DDayWidgetSchedule.entryDates(now: now, timeZone: timeZone)
    #expect(entries.count == DDayWidgetSchedule.entryCount)
    #expect(entries.count == 8)
    #expect(entries[0].date == now)
    #expect(entries[0].day == WidgetSample.day(2026, 12, 4))
    for (offset, entry) in entries.enumerated().dropFirst() {
      let parts = self.parts(entry.date, timeZone)
      #expect(parts.hour == 0 && parts.minute == 0 && parts.second == 0)
      #expect(entry.day == WidgetSample.day(2026, 12, 4).adding(days: offset))
      #expect(CalendarDay(entry.date, in: timeZone) == entry.day)
    }
  }

  @Test("일광 절약 시간이 바뀌는 날(America/New_York 2026-03-08)에도 자정")
  func daylightSaving() throws {
    let timeZone = try #require(TimeZone(identifier: "America/New_York"))
    let now = WidgetSample.date(2026, 3, 7, hour: 12, in: timeZone)
    let entries = DDayWidgetSchedule.entryDates(now: now, timeZone: timeZone)
    #expect(entries.count == 8)
    for (offset, entry) in entries.enumerated().dropFirst() {
      let parts = self.parts(entry.date, timeZone)
      #expect(parts.hour == 0 && parts.minute == 0)
      #expect(entry.day == WidgetSample.day(2026, 3, 7).adding(days: offset))
    }
    // 3월 8일 자정과 9일 자정 사이는 23시간이다.
    #expect(entries[2].date.timeIntervalSince(entries[1].date) == 23 * 3600)
  }

  @Test("개수를 바꿀 수 있고 1보다 작으면 빈 배열")
  func count() {
    let now = WidgetSample.date(2026, 12, 4, hour: 9)
    #expect(DDayWidgetSchedule.entryDates(now: now, timeZone: WidgetSample.seoul, count: 1).count == 1)
    #expect(DDayWidgetSchedule.entryDates(now: now, timeZone: WidgetSample.seoul, count: 0).isEmpty)
  }

  @Test("실패 뒤 다시 시각은 15분 뒤")
  func retry() {
    let now = WidgetSample.date(2026, 12, 4, hour: 9)
    #expect(DDayWidgetSchedule.retryDate(after: now) == now.addingTimeInterval(15 * 60))
  }
}
