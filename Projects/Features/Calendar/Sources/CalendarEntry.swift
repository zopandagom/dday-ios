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

  /// 같은 날 정렬 순위: 디데이 날짜 → N주년 → 100일 단위.
  var rank: Int {
    switch self {
    case .target, .start: 0
    case .anniversary: 1
    case .daysSince, .dayCount: 2
    }
  }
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
  /// - 연 단위를 보일지: `reminder.isEnabled && reminder.anniversary.isEnabled` (범주 안 날짜 토글은 보지 않는다).
  ///   100일 단위: `reminder.isEnabled && reminder.hundredDays.isEnabled`. 적용 여부(`isApplicable`)는 Core 가 본다.
  /// - 날짜는 `DDayCalculator.calendarDays(of:in:showsAnniversaries:showsHundredDays:today:)` (그 달 1일 ~ 마지막 날).
  /// - `.milestone(.hundredDays(n))` 은 1일째 방식이면 `.dayCount(n)`, 그 밖은 `.daysSince(n)`
  ///   (`PlannedReminder.messageKind` 와 같은 갈래).
  /// - 날마다 정렬: 종류 순위(디데이 날짜 → N주년 → 100일 단위) → `dDay.createdAt` → `dDay.id.uuidString`
  ///   (홈의 fetchAll 순서와 같은 동점 처리, 로캘 무관).
  /// - 항목이 없는 날은 키가 없다.
  static func entries(
    dDays: [DDay],
    folders: [DDayFolder],
    month: CalendarMonth,
    today: CalendarDay
  ) -> [CalendarDay: [CalendarEntry]] {
    let folderByID = Dictionary(folders.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    var result: [CalendarDay: [CalendarEntry]] = [:]
    for dDay in dDays {
      let reminder = dDay.reminder
      let days = DDayCalculator.calendarDays(
        of: dDay.schedule,
        in: month.firstDay ... month.lastDay,
        showsAnniversaries: reminder.isEnabled && reminder.anniversary.isEnabled,
        showsHundredDays: reminder.isEnabled && reminder.hundredDays.isEnabled,
        today: today
      )
      let folder = dDay.folderID.flatMap { folderByID[$0] }
      for calendarDay in days {
        let entry = CalendarEntry(
          dDay: dDay,
          folder: folder,
          kind: self.kind(of: calendarDay.mark, countingStyle: dDay.schedule.countingStyle)
        )
        result[calendarDay.day, default: []].append(entry)
      }
    }
    return result.mapValues { $0.sorted(by: self.isOrderedBefore) }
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

  private static func isOrderedBefore(_ lhs: CalendarEntry, _ rhs: CalendarEntry) -> Bool {
    if lhs.kind.rank != rhs.kind.rank {
      return lhs.kind.rank < rhs.kind.rank
    }
    if lhs.dDay.createdAt != rhs.dDay.createdAt {
      return lhs.dDay.createdAt < rhs.dDay.createdAt
    }
    return lhs.dDay.id.uuidString < rhs.dDay.id.uuidString
  }
}
