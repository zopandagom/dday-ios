/// 달력에 보이는 디데이 날짜의 종류.
public enum DDayCalendarMark: Hashable, Sendable {
  /// D-day 방식 목표일 (반복 없음은 처음 날짜, 매년 반복은 그해 날짜).
  case target
  /// D+·1일째 방식 시작일 (반복 값은 보지 않는다).
  case start
  /// N주년·100일 단위 (알림과 같은 Core 함수의 날짜).
  case milestone(Milestone)
}

/// 달력의 한 날짜와 종류.
public struct DDayCalendarDay: Hashable, Sendable {
  public let mark: DDayCalendarMark
  public let day: CalendarDay

  public init(mark: DDayCalendarMark, day: CalendarDay) {
    self.mark = mark
    self.day = day
  }
}

public extension DDayCalculator {
  /// `range`(양 끝 포함) 안에서 이 디데이를 달력에 보일 날짜. 날짜 오름차순, 한 날짜에 하나.
  /// - 디데이 날짜(늘): `originalDay` 를 구할 수 없으면(음력 표 범위 밖·없는 음력 날짜) 디데이 날짜도 기념일도 없다 ([]).
  ///   - D-day·반복 없음: 처음 날짜 `.target`.
  ///   - D-day·매년: 처음 날짜의 해(음력이면 음력 연도) 이상인 해마다 `occurrence(of:inYear:)` 가 범위 안이면 `.target`
  ///     (2/29 → 평년 2/28, 음력은 매년 반복 규칙). 처음 해 이전에는 없다.
  ///   - D+·1일째: 처음 날짜 `.start` (반복 값은 보지 않는다, `DDayStatus` 와 같다).
  /// - N주년: `showsAnniversaries` 이고 `ReminderCategory.anniversary.isApplicable(to:today:)` 일 때 범위 안의 `anniversaries`.
  /// - 100일 단위: `showsHundredDays` 이고 `ReminderCategory.hundredDays.isApplicable(to:today:)` 일 때 범위 안의
  ///   `hundredDayMilestones` (첫 값이 100 이라 시작일 전에는 없다).
  /// - 같은 날짜가 둘 이상이면 하나만: N주년 → 디데이 날짜 → 100일 단위 순으로 앞의 것
  ///   (`NotificationPlanner` 의 하루 하나 규칙의 범주 순서와 같다).
  /// - 기념일 개수는 범위 길이로 정해 임의 범위에서도 빠지지 않는다 (달력은 한 달씩 부른다).
  /// - Parameter today: 범주 적용 판단(`isApplicable`)에 넘기는 오늘. 알림·편집 화면과 같은 함수를 같은 방식으로 부르려고 받는다.
  static func calendarDays(
    of schedule: DDaySchedule,
    in range: ClosedRange<CalendarDay>,
    showsAnniversaries: Bool,
    showsHundredDays: Bool,
    today: CalendarDay
  ) -> [DDayCalendarDay] {
    guard let original = self.originalDay(of: schedule.date) else { return [] }
    let first = range.lowerBound
    let length = range.upperBound.days(from: first)
    // 앞에 넣은 것이 이긴다: N주년 → 디데이 날짜 → 100일 단위.
    var byDay: [CalendarDay: DDayCalendarMark] = [:]
    func insert(_ mark: DDayCalendarMark, on day: CalendarDay) {
      guard range.contains(day), byDay[day] == nil else { return }
      byDay[day] = mark
    }

    if showsAnniversaries, ReminderCategory.anniversary.isApplicable(to: schedule, today: today) {
      // N주년 간격은 354일 이상이다.
      for milestone in self.anniversaries(of: schedule, onOrAfter: first, limit: length / 354 + 2) {
        insert(.milestone(milestone.milestone), on: milestone.day)
      }
    }
    for day in self.dDayDays(of: schedule, original: original, in: range) {
      insert(schedule.countingStyle == .dDay ? .target : .start, on: day)
    }
    if showsHundredDays, ReminderCategory.hundredDays.isApplicable(to: schedule, today: today) {
      for milestone in self.hundredDayMilestones(of: schedule, onOrAfter: first, limit: length / 100 + 2) {
        insert(.milestone(milestone.milestone), on: milestone.day)
      }
    }
    return byDay
      .map { DDayCalendarDay(mark: $0.value, day: $0.key) }
      .sorted { $0.day < $1.day }
  }

  /// 범위 안의 디데이 날짜 (목표일·시작일). 매년 반복은 D-day 방식만.
  private static func dDayDays(
    of schedule: DDaySchedule,
    original: CalendarDay,
    in range: ClosedRange<CalendarDay>
  ) -> [CalendarDay] {
    guard schedule.countingStyle == .dDay, schedule.repeatRule == .yearly else {
      return range.contains(original) ? [original] : []
    }
    let firstYear = switch schedule.date {
    case let .solar(day): max(day.year, range.lowerBound.year)
    // 음력 연도 Y 의 날짜는 양력 Y 년이나 Y+1 년에 온다.
    case let .lunar(lunar): max(lunar.year, range.lowerBound.year - 1)
    }
    let lastYear = min(range.upperBound.year, CalendarDay.maximumYear)
    guard firstYear <= lastYear else { return [] }
    var result: [CalendarDay] = []
    for year in firstYear ... lastYear {
      guard let day = self.occurrence(of: schedule.date, inYear: year) else {
        if case .lunar = schedule.date {
          break
        }
        continue
      }
      if range.contains(day) {
        result.append(day)
      }
    }
    return result
  }
}
