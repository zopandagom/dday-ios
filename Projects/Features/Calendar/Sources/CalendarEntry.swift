import Core
import DDayStoreInterface
import Foundation

/// 고른 날 목록의 항목 종류 (문구는 `CalendarText`).
public enum CalendarEntryKind: Hashable, Sendable {
  /// D-day 방식 목표일 "D-day".
  case target
  /// D+·1일째 방식 시작일 "시작일".
  case start
  /// N주년 "1주년".
  case anniversary(years: Int)
  /// D-day·D+ 방식 100일 단위 "D+100".
  case daysSince(Int)
  /// 1일째 방식 100일 단위 "100일째".
  case dayCount(Int)
}

/// 달력의 한 날에 보이는 디데이 하나.
public struct CalendarEntry: Identifiable, Hashable, Sendable {
  public let dDay: DDay
  /// 지금 폴더 목록에서 찾은 폴더. 없거나 목록에 없으면 nil (미분류).
  public let folder: DDayFolder?
  public let kind: CalendarEntryKind

  /// 한 날에 디데이 하나라 디데이 id 로 충분하다.
  public var id: UUID { self.dDay.id }
}

/// 디데이 목록 → 한 달의 날짜별 항목 (순수 함수).
enum CalendarEntryBuilder {
  /// - 날짜와 켜짐 규칙은 `DDayCalendarRule.days(of:in:today:)` (그 달 1일 ~ 마지막 날. 달력 위젯과 같은 규칙).
  /// - `.milestone(.hundredDays(n))` 은 1일째 방식이면 `.dayCount(n)`, 그 밖은 `.daysSince(n)`
  ///   (`PlannedReminder.messageKind` 와 같은 갈래).
  /// - 날마다 정렬은 `DDayCalendarRule.isOrderedBefore` (종류 순위 → `createdAt` → id 문자열).
  /// - 항목이 없는 날은 키가 없다.
  static func entries(
    dDays: [DDay],
    folders: [DDayFolder],
    month: CalendarMonth,
    today: CalendarDay
  ) -> [CalendarDay: [CalendarEntry]] {
    let folderByID = Dictionary(folders.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    var marksByDay: [CalendarDay: [(dDay: DDay, mark: DDayCalendarMark)]] = [:]
    for dDay in dDays {
      for calendarDay in DDayCalendarRule.days(of: dDay, in: month.firstDay ... month.lastDay, today: today) {
        marksByDay[calendarDay.day, default: []].append((dDay: dDay, mark: calendarDay.mark))
      }
    }
    return marksByDay.mapValues { marks in
      marks.sorted(by: DDayCalendarRule.isOrderedBefore).map { item in
        CalendarEntry(
          dDay: item.dDay,
          folder: item.dDay.folderID.flatMap { folderByID[$0] },
          kind: self.kind(of: item.mark, countingStyle: item.dDay.schedule.countingStyle)
        )
      }
    }
  }

  private static func kind(of mark: DDayCalendarMark, countingStyle: CountingStyle) -> CalendarEntryKind {
    switch mark {
    case .target: .target
    case .start: .start
    case let .milestone(.years(years)): .anniversary(years: years)
    case let .milestone(.hundredDays(number)):
      if countingStyle == .dayOne {
        .dayCount(number)
      } else {
        .daysSince(number)
      }
    }
  }
}
