/// 기념일 목록 화면(디데이 상세의 [기념일] 행에서 여는 화면)의 한 행. 한 날에 하나.
public struct DDayTimelineRow: Hashable, Sendable, Identifiable {
  public let day: CalendarDay
  /// 그날의 디데이 날짜·기념일 (켜진 종류만, 겹치면 N주년 → 디데이 날짜 → 100일 단위 순으로 하나). nil 이면 오늘만 있는 행.
  public let mark: DDayCalendarMark?
  /// `day.days(from: today)`: 양수 = 남음(D-n), 음수 = 지남(D+n), 0 = 오늘.
  public let daysFromToday: Int

  public init(day: CalendarDay, mark: DDayCalendarMark?, daysFromToday: Int) {
    self.day = day
    self.mark = mark
    self.daysFromToday = daysFromToday
  }

  public var isToday: Bool {
    self.daysFromToday == 0
  }

  public var id: CalendarDay {
    self.day
  }
}

/// 기념일 목록 (순수 값, 디데이 상세의 [기념일] 행 요약과 그 행에서 여는 목록 화면이 쓴다).
/// 목록 첫 날부터 `end` 까지 덮은 행과, 아래로 덧붙이는 규칙.
/// - 행은 체크 값 `filter` 로 만든다 (`rows(of:in:today:filter:)`): 켜진 N주년(`DDayCalculator.anniversaries`) →
///   디데이 날짜(처음 날짜 하나, 늘) → 켜진 100일 단위(`DDayCalculator.hundredDayMilestones`). 같은 날은 앞의 것 하나이고,
///   숨긴 종류는 넣지 않으므로 겹침에서 다른 종류를 가리지 않는다. 알림 범주·`ReminderCategory.isApplicable` 은 보지 않는다.
/// - 매년 반복 D-day 는 처음 날짜만 디데이 날짜 행이고, 해마다 오는 목표일은 N주년(연 단위)이다 (`anniversaries` 의 날짜가
///   `occurrence(of:inYear: 시작 연도 + N)` 로 해마다 목표일과 같다). 달력(`calendarDays`)은 해마다 D-DAY 그대로다.
/// - 지난 쪽은 처음에 전부 만들고(위로 덧붙이지 않는다), 아래쪽만 `pageLength` 일 묶음으로 덧붙인다.
///
/// 불변식:
/// - rows 는 날짜 오름차순·날짜 유일·모두 start...end 안이고, isToday 행이 정확히 하나다 (today ∈ start...end).
/// - 여러 번 덧붙인 rows 는 start...end 한 번에 만든 rows 와 같다.
/// - `init`·`appendPage` 뒤에는 `isFinished` 이거나 마지막 행이 오늘 뒤(`daysFromToday > 0`)다.
///   그래서 끝나지 않았으면 덧붙이기를 부를 오늘 뒤 마지막 행이 늘 있다 (빈 묶음에서 덧붙이기가 멈추지 않는다).
public struct DDayTimeline: Hashable, Sendable {
  /// 한 묶음 일수 (10년).
  public static let pageLength = 3650
  /// 마지막에서 이만큼 안의 행이 나타나면 다음 묶음.
  public static let prefetchDistance = 10

  public let schedule: DDaySchedule
  public let today: CalendarDay
  /// 보일 기념일 종류. 덧붙이는 묶음도 이 값으로 만든다.
  public let filter: DDayTimelineFilter
  /// 목록 첫 날 = min(디데이 날짜(originalDay), today).
  public let start: CalendarDay
  /// 덮은 마지막 날 (포함).
  public private(set) var end: CalendarDay
  public private(set) var rows: [DDayTimelineRow]

  /// 표현 가능한 마지막 날(9999-12-31)까지 덮음 → 더 덧붙이지 않는다.
  public var isFinished: Bool {
    self.end == Self.lastDay
  }

  /// 상세 [기념일] 행의 요약 대상: 오늘·오늘 뒤 행 중 기념일(mark 있음)인 첫 행.
  /// 오늘이 기념일이면 오늘 행, 아니면 다음 기념일. 필터를 따른다 (숨긴 종류는 행이 없다).
  /// mark nil 행은 오늘만 있는 행 하나뿐이라 오늘 뒤 행은 모두 기념일이고, 불변식(끝나지 않았으면 오늘 뒤 행이 있다)으로
  /// nil 은 오늘 뒤 기념일이 없을 때(9999 끝, 또는 둘 다 끄고 디데이 날짜가 지났거나 오늘)만 생긴다.
  /// 덧붙이기는 뒤에만 붙으므로 이 값을 바꾸지 않는다.
  public var highlight: DDayTimelineRow? {
    self.rows.first { $0.daysFromToday >= 0 && $0.mark != nil }
  }

  /// 날짜를 구할 수 없으면(`DDayCalculator.originalDay == nil`: 음력 표 범위 밖·없는 음력 날짜) nil.
  /// end = max(today + pageLength − 1, extendingThrough ?? today), 9999-12-31 을 넘으면 그 날.
  /// 그 범위에 오늘 뒤 행이 없으면 행이 생기거나 끝날 때까지 묶음을 이어 붙인다
  /// (둘 다 끄면 행이 처음 날짜·오늘뿐이라 9999-12-31 까지 이어 붙여 끝나지만, 묶음마다 범위 확인뿐이라 가볍다).
  /// - Parameter filter: 보일 기념일 종류. 기본값이 없다 (부르는 곳이 디데이에 저장된 값을 빠뜨리지 않게).
  /// - Parameter extendingThrough: 오늘이 바뀌어 다시 만들 때 이미 덮었던 끝을 줄이지 않으려고 넘긴다.
  public init?(
    schedule: DDaySchedule,
    today: CalendarDay,
    filter: DDayTimelineFilter,
    extendingThrough: CalendarDay? = nil
  ) {
    guard let original = DDayCalculator.originalDay(of: schedule.date) else { return nil }
    let start = min(original, today)
    var end = today.adding(days: Self.pageLength - 1) ?? Self.lastDay
    if let extendingThrough, extendingThrough > end {
      end = extendingThrough
    }
    self.schedule = schedule
    self.today = today
    self.filter = filter
    self.start = start
    self.end = end
    self.rows = Self.rows(of: schedule, in: start ... end, today: today, filter: filter)
    // 빈 앞 구간(오늘 < 디데이 날짜가 10년 넘게 먼 경우): 오늘 뒤 행이 생기거나 끝날 때까지.
    while !self.isFinished, (self.rows.last?.daysFromToday ?? 0) <= 0 {
      self.appendOnePage()
    }
  }

  /// `day` 행이 나타났을 때 다음 묶음이 필요한지: 끝나지 않았고 rows 가 비지 않았고
  /// `day >= rows[max(0, rows.count - prefetchDistance)].day`.
  public func shouldAppendPage(whenRowAppears day: CalendarDay) -> Bool {
    guard !self.isFinished, !self.rows.isEmpty else { return false }
    return day >= self.rows[max(0, self.rows.count - Self.prefetchDistance)].day
  }

  /// 다음 묶음: (end + 1) ... min(end + pageLength, 9999-12-31). isFinished 면 아무것도 안 한다.
  /// 붙인 묶음이 비면 행이 하나 이상 늘거나 isFinished 가 될 때까지 같은 호출 안에서 다음 묶음을 이어 붙인다
  /// (묶음마다 end 가 늘고 상한이 9999-12-31 이라 끝난다).
  public mutating func appendPage() {
    let count = self.rows.count
    while !self.isFinished {
      self.appendOnePage()
      if self.rows.count > count {
        return
      }
    }
  }

  /// 묶음 하나: (end + 1) ... min(end + pageLength, 9999-12-31).
  private mutating func appendOnePage() {
    guard !self.isFinished, let first = self.end.adding(days: 1) else { return }
    let last = self.end.adding(days: Self.pageLength) ?? Self.lastDay
    self.rows += Self.rows(of: self.schedule, in: first ... last, today: self.today, filter: self.filter)
    self.end = last
  }

  /// range 안의 행. 앞에 넣은 것이 이긴다: 켜진 N주년 → 디데이 날짜(처음 날짜 하나, 늘) → 켜진 100일 단위.
  /// 숨긴 종류는 넣지 않으므로(넣고 나서 지우지 않는다) 같은 날 다른 종류를 가리지 않는다.
  /// range 가 today 를 포함하는데 today 에 행이 없으면 mark nil 행을 날짜 순서 자리에 넣는다.
  /// 날짜를 구할 수 없으면(`originalDay == nil`) 기념일 행도 없다 (`init` 은 그 전에 nil).
  static func rows(
    of schedule: DDaySchedule,
    in range: ClosedRange<CalendarDay>,
    today: CalendarDay,
    filter: DDayTimelineFilter
  ) -> [DDayTimelineRow] {
    var byDay: [CalendarDay: DDayCalendarMark] = [:]
    if let original = DDayCalculator.originalDay(of: schedule.date) {
      let first = range.lowerBound
      let length = range.upperBound.days(from: first)
      func insert(_ mark: DDayCalendarMark, on day: CalendarDay) {
        guard range.contains(day), byDay[day] == nil else { return }
        byDay[day] = mark
      }
      if filter.showsAnniversaries {
        // 반복 없음·D+·1일째는 원래 N주년, 매년 반복 D-day 는 해마다 오는 목표일(N ≥ 1)이 N주년이다.
        // 둘 다 같은 함수의 같은 날짜다. N주년 간격은 354일 이상이다.
        for milestone in DDayCalculator.anniversaries(of: schedule, onOrAfter: first, limit: length / 354 + 2) {
          insert(.milestone(milestone.milestone), on: milestone.day)
        }
      }
      // 디데이 날짜는 늘, 매년 반복도 처음 날짜 하나. N주년은 N ≥ 1 이라 이 날과 겹치지 않는다.
      insert(schedule.countingStyle == .dDay ? .target : .start, on: original)
      if filter.showsHundredDays {
        for milestone in DDayCalculator.hundredDayMilestones(of: schedule, onOrAfter: first, limit: length / 100 + 2) {
          insert(.milestone(milestone.milestone), on: milestone.day)
        }
      }
    }
    var rows = byDay
      .map { DDayTimelineRow(day: $0.key, mark: $0.value, daysFromToday: $0.key.days(from: today)) }
      .sorted { $0.day < $1.day }
    if range.contains(today), !rows.contains(where: { $0.day == today }) {
      let index = rows.firstIndex { $0.day > today } ?? rows.endIndex
      rows.insert(DDayTimelineRow(day: today, mark: nil, daysFromToday: 0), at: index)
    }
    return rows
  }

  /// 9999-12-31 (`CalendarDay` 표현 범위의 마지막 날).
  static let lastDay = CalendarDay(unchecked: CalendarDay.maximumYear, 12, 31)
}
