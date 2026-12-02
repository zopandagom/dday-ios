import Foundation

/// 하루 안의 시각(시·분). 시간대는 알림을 예약하는 쪽이 기기 시간대로 해석한다.
public struct TimeOfDay: Hashable, Comparable, Sendable, CustomStringConvertible {
  public let hour: Int
  public let minute: Int

  /// 0~23시, 0~59분만 만든다.
  public init?(hour: Int, minute: Int) {
    guard (0 ... 23).contains(hour), (0 ... 59).contains(minute) else { return nil }
    self.hour = hour
    self.minute = minute
  }

  /// `date` 가 `timeZone`(그레고리력)에서 몇 시 몇 분인지로 만든다 (초는 버린다). 알림 계획의 "지금"과 편집 화면 시각 선택기가 쓴다.
  public init(_ date: Date, in timeZone: TimeZone) {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = timeZone
    let components = calendar.dateComponents([.hour, .minute], from: date)
    self.init(uncheckedHour: components.hour ?? 0, minute: components.minute ?? 0)
  }

  /// 기본 알림 시각, 오전 9시.
  public static let defaultReminderTime = TimeOfDay(uncheckedHour: 9, minute: 0)

  private init(uncheckedHour hour: Int, minute: Int) {
    self.hour = hour
    self.minute = minute
  }

  public static func < (lhs: TimeOfDay, rhs: TimeOfDay) -> Bool {
    (lhs.hour, lhs.minute) < (rhs.hour, rhs.minute)
  }

  public var description: String {
    "\(self.hour):\(self.minute < 10 ? "0" : "")\(self.minute)"
  }
}

/// 알림을 계획할 디데이 하나.
public struct ReminderSource: Hashable, Sendable {
  public let dDayID: UUID
  public let schedule: DDaySchedule
  /// 공통 알림 시각.
  public let time: TimeOfDay
  /// 범주별 며칠 전 (0 = 당일). 음수는 무시하고 중복은 하나로 친다. 비어 있으면 그 범주 알림 없음.
  /// 이 디데이에 적용되지 않는 범주(`ReminderCategory.isApplicable`)의 날짜는 넘겨도 계획기가 예약하지 않는다.
  public let dDayDaysBefore: [Int]
  public let anniversaryDaysBefore: [Int]
  public let hundredDayDaysBefore: [Int]

  /// 기본값이 없다: 호출부가 저장된 범주 설정을 빠뜨리지 않게 한다.
  public init(
    dDayID: UUID,
    schedule: DDaySchedule,
    time: TimeOfDay,
    dDayDaysBefore: [Int],
    anniversaryDaysBefore: [Int],
    hundredDayDaysBefore: [Int]
  ) {
    self.dDayID = dDayID
    self.schedule = schedule
    self.time = time
    self.dDayDaysBefore = dDayDaysBefore
    self.anniversaryDaysBefore = anniversaryDaysBefore
    self.hundredDayDaysBefore = hundredDayDaysBefore
  }

  /// 범주의 며칠 전 (넘긴 값 그대로).
  public func daysBefore(for category: ReminderCategory) -> [Int] {
    switch category {
    case .dDay: self.dDayDaysBefore
    case .anniversary: self.anniversaryDaysBefore
    case .hundredDays: self.hundredDayDaysBefore
    }
  }
}

/// 예약할 알림 하나.
public struct PlannedReminder: Hashable, Sendable {
  public let dDayID: UUID
  public let daysBefore: Int
  /// 알림이 가리키는 날짜 (알림 문구용): 디데이 날짜 또는 기념일 날짜
  public let eventDay: CalendarDay
  /// 알림을 울릴 날짜
  public let day: CalendarDay
  public let time: TimeOfDay
  /// 기념일 알림이면 그 기념일 (알림 문구용: "100일", "1주년"). 범주도 이것으로 구분한다 (`category`).
  /// nil = 디데이 날짜 자체 (dDay 방식의 목표일, D+·1일째 방식의 시작일).
  public let milestone: Milestone?

  public init(
    dDayID: UUID,
    daysBefore: Int,
    eventDay: CalendarDay,
    day: CalendarDay,
    time: TimeOfDay,
    milestone: Milestone?
  ) {
    self.dDayID = dDayID
    self.daysBefore = daysBefore
    self.eventDay = eventDay
    self.day = day
    self.time = time
    self.milestone = milestone
  }

  /// 알림 범주: `milestone` 이 nil 이면 디데이 알림, `.years` 면 연 단위, `.hundredDays` 면 100일 단위.
  public var category: ReminderCategory {
    switch self.milestone {
    case .none: .dDay
    case .years: .anniversary
    case .hundredDays: .hundredDays
    }
  }
}

/// 디데이 목록에서 예약할 로컬 알림을 고른다 (순수 로직). iOS 예약 한도 64개라 가까운 순 최대 60개만 고르고,
/// 앱 실행·복귀·디데이 변경 때 다시 계산한다 (PRODUCT §2).
/// 범주(`ReminderCategory`)마다 알린다: 디데이 알림(D-day 방식 목표일, D+·1일째 방식 시작일), 연 단위(N주년),
/// 100일 단위. 범주는 `ReminderCategory.isApplicable` 가 적용된다고 볼 때만 예약하고, 디데이 하나당 알림 날짜 하나만 남긴다.
public enum NotificationPlanner {
  public static let maximumCount = 60
  /// 매년 반복하는 dDay 방식 디데이의 다음 날짜, 그리고 N주년 기념일을 이만큼까지 알린다.
  public static let yearlyOccurrenceCount = 2
  /// 100일 단위 기념일을 이만큼까지 알린다.
  public static let hundredDayOccurrenceCount = 2

  /// - 범주마다 그 범주의 N일 전으로 후보를 만든다. 적용되지 않는 범주(`ReminderCategory.isApplicable`)는 날짜가 있어도 뺀다.
  ///   - 디데이 알림: D-day 방식은 다음 목표일(매년이면 `yearlyOccurrenceCount` 번), D+·1일째 방식은 시작일이
  ///     오늘 이후(오늘 포함)면 시작일(반복 규칙은 보지 않는다). 날짜마다 N일 전.
  ///   - 연 단위·100일 단위: N일 전마다 알림 날짜가 오늘 이후인 다음 기념일을 종류별로 정해진 개수까지 (기준 = 오늘 + N일).
  ///     세는 방식과 무관하게 디데이 날짜(D-day 방식은 처음 날짜)부터 센다.
  /// - 지난 알림과 오늘이면서 시각이 `now` 이하인 알림은 뺀다.
  /// - 디데이 하나당 알림 날짜 하나: 같은 디데이·같은 날의 후보 중 N일 전이 작은 것, 같으면 연 단위 → 디데이 → 100일 단위
  ///   순으로 하나만 남긴다 (자르기 전). 그래서 같은 날·같은 N 의 100일 단위와 N주년은 N주년 하나가 된다.
  /// - 날짜 → 시각 → 디데이 id → 며칠 전 순으로 정렬해 `limit` 개로 자른다.
  public static func plan(
    _ sources: [ReminderSource],
    today: CalendarDay,
    now: TimeOfDay,
    limit: Int = maximumCount
  ) -> [PlannedReminder] {
    var reminders = sources.flatMap { self.candidates(of: $0, today: today) }
    reminders.removeAll { $0.day < today || ($0.day == today && $0.time <= now) }
    reminders = self.onePerDay(reminders)
    reminders.sort { lhs, rhs in
      if lhs.day != rhs.day {
        return lhs.day < rhs.day
      }
      if lhs.time != rhs.time {
        return lhs.time < rhs.time
      }
      if lhs.dDayID != rhs.dDayID {
        return lhs.dDayID.uuidString < rhs.dDayID.uuidString
      }
      return lhs.daysBefore < rhs.daysBefore
    }
    return Array(reminders.prefix(max(limit, 0)))
  }

  /// 디데이 하나의 알림 후보 (지난 알림을 빼기 전).
  private static func candidates(of source: ReminderSource, today: CalendarDay) -> [PlannedReminder] {
    let schedule = source.schedule
    func offsets(_ category: ReminderCategory) -> [Int] {
      guard category.isApplicable(to: schedule, today: today) else { return [] }
      return Set(source.daysBefore(for: category).filter { $0 >= 0 }).sorted()
    }
    func reminder(_ eventDay: CalendarDay, _ offset: Int, _ milestone: Milestone?) -> PlannedReminder? {
      eventDay.adding(days: -offset).map { day in
        PlannedReminder(
          dDayID: source.dDayID,
          daysBefore: offset,
          eventDay: eventDay,
          day: day,
          time: source.time,
          milestone: milestone
        )
      }
    }
    var result: [PlannedReminder] = []
    let dDayOffsets = offsets(.dDay)
    if !dDayOffsets.isEmpty {
      let events: [CalendarDay] = if schedule.countingStyle == .dDay {
        DDayCalculator.occurrences(
          of: schedule,
          onOrAfter: today,
          limit: schedule.repeatRule == .yearly ? self.yearlyOccurrenceCount : 1
        )
      } else {
        DDayCalculator.originalDay(of: schedule.date).map { $0 >= today ? [$0] : [] } ?? []
      }
      result += events.flatMap { eventDay in dDayOffsets.compactMap { reminder(eventDay, $0, nil) } }
    }
    for offset in offsets(.anniversary) {
      guard let base = today.adding(days: offset) else { continue }
      result += DDayCalculator.anniversaries(of: schedule, onOrAfter: base, limit: self.yearlyOccurrenceCount)
        .compactMap { reminder($0.day, offset, $0.milestone) }
    }
    for offset in offsets(.hundredDays) {
      guard let base = today.adding(days: offset) else { continue }
      result += DDayCalculator.hundredDayMilestones(
        of: schedule,
        onOrAfter: base,
        limit: self.hundredDayOccurrenceCount
      ).compactMap { reminder($0.day, offset, $0.milestone) }
    }
    return result
  }

  /// 같은 (디데이, 알림 날짜) 의 후보 중 하나만 남긴다: N일 전이 작은 것, 같으면 범주 우선순위가 앞선 것.
  /// 같은 디데이·같은 범주·같은 날·같은 N 의 후보는 생기지 않아(같은 범주의 기념일 날짜는 서로 다르다) 결과가 결정적이다.
  private static func onePerDay(_ reminders: [PlannedReminder]) -> [PlannedReminder] {
    struct Key: Hashable {
      let dDayID: UUID
      let day: CalendarDay
    }
    func precedes(_ lhs: PlannedReminder, _ rhs: PlannedReminder) -> Bool {
      if lhs.daysBefore != rhs.daysBefore {
        return lhs.daysBefore < rhs.daysBefore
      }
      return self.priority(of: lhs.category) < self.priority(of: rhs.category)
    }
    var kept: [Key: PlannedReminder] = [:]
    for reminder in reminders {
      let key = Key(dDayID: reminder.dDayID, day: reminder.day)
      if let current = kept[key], !precedes(reminder, current) {
        continue
      }
      kept[key] = reminder
    }
    return Array(kept.values)
  }

  /// 하루 하나 규칙에서 같은 N일 전끼리의 우선순위 (작을수록 남는다): 연 단위 → 디데이 → 100일 단위.
  private static func priority(of category: ReminderCategory) -> Int {
    switch category {
    case .anniversary: 0
    case .dDay: 1
    case .hundredDays: 2
    }
  }
}
