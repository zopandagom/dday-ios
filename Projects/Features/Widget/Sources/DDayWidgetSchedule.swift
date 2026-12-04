import Core
import Foundation
import WidgetKit

/// 타임라인 항목 날짜: 지금 + 다음 `count - 1` 번의 자정 (그 시간대의 그레고리력 하루 시작).
public enum DDayWidgetSchedule {
  /// 한 타임라인의 항목 수 (지금 + 7번의 자정).
  public static let entryCount = 8
  /// 저장소를 읽지 못했을 때 다시 만들 때까지.
  public static let retryInterval: Duration = .seconds(15 * 60)

  /// 첫 항목은 `now`, 나머지는 `startOfDay(now)` 에 1…`count - 1` 일을 더한 날의 하루 시작(DST 안전:
  /// `date(byAdding: .day)` 뒤 다시 `startOfDay`). `day` 는 그 시각의 `CalendarDay(date, in: timeZone)`.
  /// 9999년 끝처럼 더할 수 없으면 거기서 멈춘다. `count` 가 1 보다 작으면 빈 배열.
  public static func entryDates(
    now: Date,
    timeZone: TimeZone,
    count: Int = entryCount
  ) -> [(date: Date, day: CalendarDay)] {
    guard count >= 1 else { return [] }
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = timeZone
    let start = calendar.startOfDay(for: now)
    var result: [(date: Date, day: CalendarDay)] = [(now, CalendarDay(now, in: timeZone))]
    for offset in 1 ..< count {
      guard let added = calendar.date(byAdding: .day, value: offset, to: start) else { break }
      let midnight = calendar.startOfDay(for: added)
      result.append((midnight, CalendarDay(midnight, in: timeZone)))
    }
    return result
  }

  /// 실패 뒤 다시 만들 시각 (`now + retryInterval`).
  static func retryDate(after now: Date) -> Date {
    now.addingTimeInterval(TimeInterval(self.retryInterval.components.seconds))
  }
}

/// 디데이 위젯의 타임라인 항목.
public struct DDayWidgetEntry: TimelineEntry, Sendable {
  public let date: Date
  /// 이 항목의 "오늘".
  public let day: CalendarDay
  public let content: DDayWidgetContent

  public init(date: Date, day: CalendarDay, content: DDayWidgetContent) {
    self.date = date
    self.day = day
    self.content = content
  }
}
