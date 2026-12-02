import Testing
@testable import Core

extension DDayTimelineTests {
  static let allFilters: [DDayTimelineFilter] = [
    .all,
    DDayTimelineFilter(showsHundredDays: false, showsAnniversaries: true),
    DDayTimelineFilter(showsHundredDays: true, showsAnniversaries: false),
    DDayTimelineFilter(showsHundredDays: false, showsAnniversaries: false),
  ]

  static let noneShown = DDayTimelineFilter(showsHundredDays: false, showsAnniversaries: false)

  func isYears(_ row: DDayTimelineRow) -> Bool {
    if case .milestone(.years) = row.mark {
      return true
    }
    return false
  }

  func isHundredDays(_ row: DDayTimelineRow) -> Bool {
    if case .milestone(.hundredDays) = row.mark {
      return true
    }
    return false
  }

  // MARK: - 매년 반복 → N주년

  @Test("매년 반복 양력 2024-05-10: 2024 목표일, 2025 1주년, 2026 2주년")
  func yearlyBecomesAnniversaries() throws {
    let timeline = try self.timeline(self.solar(2024, 5, 10, .yearly))
    #expect(timeline.rows.first { $0.day == self.day(2024, 5, 10) }?.mark == .target)
    #expect(timeline.rows.first { $0.day == self.day(2025, 5, 10) }?.mark == .milestone(.years(1)))
    #expect(timeline.rows.first { $0.day == self.day(2026, 5, 10) }?.mark == .milestone(.years(2)))
    self.expectInvariants(timeline)
  }

  @Test("매년 반복 처음 날짜가 미래(2030): 그 앞에 연 단위 행 없음, 2030 목표일, 2031 1주년")
  func yearlyFutureFirstDateAnniversaries() throws {
    let timeline = try self.timeline(self.solar(2030, 5, 10, .yearly))
    #expect(!timeline.rows.contains { self.isYears($0) && $0.day < self.day(2030, 5, 10) })
    #expect(timeline.rows.first { $0.day == self.day(2030, 5, 10) }?.mark == .target)
    #expect(timeline.rows.first { $0.day == self.day(2031, 5, 10) }?.mark == .milestone(.years(1)))
    self.expectInvariants(timeline)
  }

  @Test("매년 반복 2/29: 평년 2/28 N주년, 윤년 2/29")
  func yearlyLeapDayAnniversaries() throws {
    let timeline = try self.timeline(self.solar(2024, 2, 29, .yearly))
    #expect(timeline.rows.first { $0.day == self.day(2024, 2, 29) }?.mark == .target)
    #expect(timeline.rows.first { $0.day == self.day(2025, 2, 28) }?.mark == .milestone(.years(1)))
    #expect(timeline.rows.first { $0.day == self.day(2028, 2, 29) }?.mark == .milestone(.years(4)))
    self.expectInvariants(timeline)
  }

  @Test("음력 매년(2020 윤4월 1일): N 은 음력 연도 차, 날짜는 그해 occurrence, 2050 뒤 연 단위 없음")
  func yearlyLunarLeapMonthAnniversaries() throws {
    let date = DDayDate.lunar(LunarDate(year: 2020, month: 4, day: 1, isLeapMonth: true))
    var timeline = try self.timeline(DDaySchedule(date: date, repeatRule: .yearly))
    while timeline.end.year < 2060 {
      timeline.appendPage()
    }
    let first = try #require(DDayCalculator.originalDay(of: date))
    #expect(timeline.rows.first { $0.day == first }?.mark == .target)
    let years = timeline.rows.compactMap { row -> (Int, CalendarDay)? in
      guard case let .milestone(.years(number)) = row.mark else { return nil }
      return (number, row.day)
    }
    #expect(years.map(\.0) == Array(1 ... 30))
    #expect(years.allSatisfy { DDayCalculator.occurrence(of: date, inYear: 2020 + $0.0) == $0.1 })
    #expect(timeline.rows.filter { $0.day.year >= 2052 }.allSatisfy { self.isHundredDays($0) })
    self.expectInvariants(timeline)
  }

  // MARK: - 거르기

  @Test("연 단위 끔: 매년 반복은 처음 날짜 목표일 하나 + 100일 단위 + 오늘")
  func anniversariesOffYearly() throws {
    let filter = DDayTimelineFilter(showsHundredDays: true, showsAnniversaries: false)
    let timeline = try self.timeline(self.solar(2024, 5, 10, .yearly), filter: filter)
    #expect(timeline.rows.filter { $0.mark == .target }.map(\.day) == [self.day(2024, 5, 10)])
    #expect(!timeline.rows.contains { self.isYears($0) })
    #expect(timeline.rows.contains { self.isHundredDays($0) })
    #expect(timeline.rows.allSatisfy { $0.mark == .target || self.isHundredDays($0) || $0.mark == nil })
    self.expectInvariants(timeline)
  }

  @Test("연 단위 끔: 반복 없음 D-day 는 N주년 없음")
  func anniversariesOffNonRepeating() throws {
    let filter = DDayTimelineFilter(showsHundredDays: true, showsAnniversaries: false)
    let timeline = try self.timeline(self.solar(2020, 5, 10), filter: filter)
    #expect(!timeline.rows.contains { self.isYears($0) })
    #expect(timeline.rows.first?.mark == .target)
    self.expectInvariants(timeline)
  }

  @Test("100일 단위 끔: 100일 단위 행 없음, N주년은 그대로", arguments: [CountingStyle.dDay, .dPlus, .dayOne])
  func hundredDaysOff(style: CountingStyle) throws {
    let filter = DDayTimelineFilter(showsHundredDays: false, showsAnniversaries: true)
    let timeline = try self.timeline(self.solar(2020, 5, 10, .none, style), filter: filter)
    #expect(!timeline.rows.contains { self.isHundredDays($0) })
    #expect(timeline.rows.first { $0.day == self.day(2021, 5, 10) }?.mark == .milestone(.years(1)))
    self.expectInvariants(timeline)
  }

  @Test("둘 다 끔·디데이 날짜 지남: 처음 날짜와 오늘 두 행, 9999 까지 덮어 끝남, highlight nil")
  func noneShownPastDate() throws {
    for repeatRule in RepeatRule.allCases {
      let timeline = try self.timeline(self.solar(2020, 5, 10, repeatRule), filter: Self.noneShown)
      #expect(timeline.rows == [
        DDayTimelineRow(
          day: self.day(2020, 5, 10),
          mark: .target,
          daysFromToday: self.day(2020, 5, 10).days(from: self.today)
        ),
        DDayTimelineRow(day: self.today, mark: nil, daysFromToday: 0),
      ])
      #expect(timeline.isFinished)
      #expect(timeline.end == self.day(9999, 12, 31))
      #expect(timeline.highlight == nil)
      self.expectInvariants(timeline)
    }
  }

  @Test("둘 다 끔·디데이 날짜 미래: 오늘과 디데이 날짜 두 행, highlight 는 디데이 날짜, 덧붙이면 행 그대로 끝남")
  func noneShownFutureDate() throws {
    let date = self.day(2050, 1, 1)
    var timeline = try self.timeline(self.solar(2050, 1, 1, .none, .dPlus), filter: Self.noneShown)
    let expected = [
      DDayTimelineRow(day: self.today, mark: nil, daysFromToday: 0),
      DDayTimelineRow(day: date, mark: .start, daysFromToday: date.days(from: self.today)),
    ]
    #expect(timeline.rows == expected)
    #expect(timeline.highlight == expected[1])
    self.expectInvariants(timeline)
    timeline.appendPage()
    #expect(timeline.rows == expected)
    #expect(timeline.isFinished)
    self.expectInvariants(timeline)
  }

  @Test("둘 다 끔·디데이 날짜 = 오늘: 한 행, highlight 는 그 행")
  func noneShownDateIsToday() throws {
    let timeline = try self.timeline(self.solar(2026, 12, 2), filter: Self.noneShown)
    let row = DDayTimelineRow(day: self.today, mark: .target, daysFromToday: 0)
    #expect(timeline.rows == [row])
    #expect(timeline.isFinished)
    #expect(timeline.highlight == row)
    self.expectInvariants(timeline)
  }

  @Test(
    "겹침은 켜진 종류끼리: 2004-03-01 D+ 의 2027-03-01 (23주년 = 8400일)",
    arguments: zip(
      Self.allFilters,
      [DDayCalendarMark?.some(.milestone(.years(23))), .milestone(.years(23)), .milestone(.hundredDays(8400)), nil]
    )
  )
  func overlapFollowsFilter(filter: DDayTimelineFilter, mark: DDayCalendarMark?) throws {
    let timeline = try self.timeline(self.solar(2004, 3, 1, .none, .dPlus), filter: filter)
    let expected: [DDayCalendarMark?] = mark.map { [$0] } ?? []
    #expect(timeline.rows.filter { $0.day == self.day(2027, 3, 1) }.map(\.mark) == expected)
    self.expectInvariants(timeline)
  }

  @Test("오늘이 숨긴 기념일이면 오늘 행은 mark nil (D+ 시작 오늘−100, 100일 단위 끔)")
  func todayHiddenMilestone() throws {
    let start = try self.after(self.today, -100)
    let filter = DDayTimelineFilter(showsHundredDays: false, showsAnniversaries: true)
    let timeline = try self.timeline(DDaySchedule(date: .solar(start), countingStyle: .dPlus), filter: filter)
    #expect(timeline.rows.filter { $0.day == self.today } == [DDayTimelineRow(
      day: self.today,
      mark: nil,
      daysFromToday: 0
    )])
    #expect(timeline.highlight?.mark == .milestone(.years(1)))
    self.expectInvariants(timeline)
  }

  // MARK: - 덧붙이기

  private static let pagingSchedules: [DDaySchedule] = [
    DDaySchedule(date: .solar(CalendarDay(unchecked: 2020, 5, 10))),
    DDaySchedule(date: .solar(CalendarDay(unchecked: 1900, 1, 31)), repeatRule: .yearly),
    DDaySchedule(date: .lunar(LunarDate(year: 1990, month: 8, day: 15)), repeatRule: .yearly),
  ]

  @Test(
    "덧붙인 rows 는 같은 필터로 한 번에 만든 rows 와 같다",
    arguments: Self.allFilters,
    Self.pagingSchedules
  )
  func pagingMatchesOneShot(filter: DDayTimelineFilter, schedule: DDaySchedule) throws {
    var timeline = try self.timeline(schedule, filter: filter)
    #expect(timeline.filter == filter)
    var calls = 0
    while !timeline.isFinished, calls < 5 {
      let count = timeline.rows.count
      timeline.appendPage()
      #expect(timeline.rows.count > count || timeline.isFinished)
      calls += 1
    }
    #expect(timeline.rows == DDayTimeline.rows(
      of: schedule,
      in: timeline.start ... timeline.end,
      today: self.today,
      filter: filter
    ))
    self.expectInvariants(timeline)
  }

  @Test("연 단위만 + 음력 매년(1990): 덧붙일 때마다 행이 늘거나 끝나고, 2050 뒤 첫 덧붙이기 한 번에 끝난다")
  func anniversariesOnlyLunarFinishes() throws {
    let filter = DDayTimelineFilter(showsHundredDays: false, showsAnniversaries: true)
    let schedule = DDaySchedule(date: .lunar(LunarDate(year: 1990, month: 8, day: 15)), repeatRule: .yearly)
    var timeline = try self.timeline(schedule, filter: filter)
    var calls = 0
    while !timeline.isFinished, calls < 10 {
      let count = timeline.rows.count
      let lastYearsBefore = timeline.rows.last { self.isYears($0) }?.milestone
      timeline.appendPage()
      #expect(timeline.rows.count > count || timeline.isFinished)
      // 2050 의 마지막 N주년이 이미 들어 있었으면 이 한 번에 끝난다.
      if lastYearsBefore == .years(60) {
        #expect(timeline.isFinished)
      }
      calls += 1
    }
    #expect(timeline.isFinished)
    #expect(timeline.end == self.day(9999, 12, 31))
    #expect(timeline.rows.last { self.isYears($0) }?.milestone == .years(60))
    #expect(timeline.rows.last?.day.year == 2050)
    self.expectInvariants(timeline)
  }

  // MARK: - 값

  @Test("필터가 다르면 timeline 도 다르다")
  func filterAffectsEquality() throws {
    let schedule = self.solar(2020, 5, 10)
    let timelines = try Self.allFilters.map { try self.timeline(schedule, filter: $0) }
    #expect(Set(timelines).count == Self.allFilters.count)
    #expect(try self.timeline(schedule) == self.timeline(schedule, filter: .all))
  }

  @Test("기본값 .all 은 둘 다 켜짐")
  func defaultFilter() {
    #expect(DDayTimelineFilter.all == DDayTimelineFilter(showsHundredDays: true, showsAnniversaries: true))
    #expect(DDayTimelineFilter() == .all)
  }
}

private extension DDayTimelineRow {
  var milestone: Milestone? {
    if case let .milestone(milestone) = self.mark {
      return milestone
    }
    return nil
  }
}
