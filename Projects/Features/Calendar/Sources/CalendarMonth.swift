import Core

/// 달력의 한 달 (그레고리력). 1년 1월 ~ 9999년 12월 (`CalendarDay` 범위).
public struct CalendarMonth: Hashable, Sendable, Comparable {
  public let year: Int
  public let month: Int
  /// 1일.
  public let firstDay: CalendarDay
  /// 마지막 날.
  public let lastDay: CalendarDay

  /// 1...9999 년, 1...12 월 밖이면 nil.
  public init?(year: Int, month: Int) {
    guard let first = CalendarDay(year: year, month: month, day: 1),
          let last = CalendarDay(year: year, month: month, day: CalendarDay.numberOfDays(year: year, month: month))
    else {
      return nil
    }
    self.year = year
    self.month = month
    self.firstDay = first
    self.lastDay = last
  }

  public init(containing day: CalendarDay) {
    self.year = day.year
    self.month = day.month
    // 있는 날짜의 연·월이라 1일·마지막 날도 늘 있다. 값이 없으면 그 날짜로 둔다(일어나지 않음).
    self.firstDay = day.adding(days: 1 - day.day) ?? day
    let numberOfDays = CalendarDay.numberOfDays(year: day.year, month: day.month)
    self.lastDay = day.adding(days: numberOfDays - day.day) ?? day
  }

  /// 1일부터 마지막 날까지.
  public var days: [CalendarDay] {
    (0 ... self.lastDay.days(from: self.firstDay)).compactMap { self.firstDay.adding(days: $0) }
  }

  public func contains(_ day: CalendarDay) -> Bool {
    day.year == self.year && day.month == self.month
  }

  /// `months` 달 뒤(음수면 앞)의 달. 범위(1년 1월 ~ 9999년 12월) 밖이면 nil.
  public func adding(months: Int) -> CalendarMonth? {
    let (index, overflow) = (self.year * 12 + self.month - 1).addingReportingOverflow(months)
    guard !overflow else { return nil }
    let year = index >= 0 ? index / 12 : -1
    return CalendarMonth(year: year, month: index - year * 12 + 1)
  }

  public static func < (lhs: CalendarMonth, rhs: CalendarMonth) -> Bool {
    (lhs.year, lhs.month) < (rhs.year, rhs.month)
  }
}

/// 월 그리드: 일요일 시작 7열, 그 달을 덮는 주만(4~6주). 앞뒤 달 칸은 nil(빈 칸).
/// 주 시작은 기기 지역과 무관하게 일요일이다 (앱 언어 ko·en 의 기본 지역이 모두 일요일 시작, PRODUCT §2 "달력 보기").
public struct CalendarMonthGrid: Hashable, Sendable {
  public let month: CalendarMonth
  /// 주마다 7칸. 그 달 날짜가 아니면 nil.
  public let weeks: [[CalendarDay?]]

  public init(month: CalendarMonth) {
    self.month = month
    let leading = Self.weekdayIndex(of: month.firstDay)
    let cells: [CalendarDay?] = Array(repeating: nil, count: leading) + month.days.map(Optional.some)
    let trailing = (7 - cells.count % 7) % 7
    let padded = cells + Array(repeating: nil, count: trailing)
    self.weeks = stride(from: 0, to: padded.count, by: 7).map { Array(padded[$0 ..< $0 + 7]) }
  }

  /// 요일 번호 0(일)~6(토). JDN 으로 구해 Foundation 달력·시간대와 무관하다 (JDN 0 은 월요일).
  static func weekdayIndex(of day: CalendarDay) -> Int {
    (day.julianDayNumber + 1) % 7
  }
}
