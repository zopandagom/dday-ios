import Testing
@testable import Core

struct DDayTimelineTests {
  let today = CalendarDay(unchecked: 2026, 12, 2)

  func day(_ year: Int, _ month: Int, _ day: Int) -> CalendarDay {
    CalendarDay(unchecked: year, month, day)
  }

  func solar(
    _ year: Int,
    _ month: Int,
    _ day: Int,
    _ repeatRule: RepeatRule = .none,
    _ style: CountingStyle = .dDay
  ) -> DDaySchedule {
    DDaySchedule(date: .solar(self.day(year, month, day)), repeatRule: repeatRule, countingStyle: style)
  }

  /// `filter` 기본값 `.all` 은 테스트 도우미에만 있다 (`DDayTimeline.init` 에는 기본값이 없다).
  func timeline(
    _ schedule: DDaySchedule,
    today: CalendarDay? = nil,
    filter: DDayTimelineFilter = .all
  ) throws -> DDayTimeline {
    try #require(DDayTimeline(schedule: schedule, today: today ?? self.today, filter: filter))
  }

  func after(_ day: CalendarDay, _ days: Int) throws -> CalendarDay {
    try #require(day.adding(days: days))
  }

  /// 불변식: 오름차순·날짜 유일·범위 안, 오늘 행 정확히 하나, daysFromToday 값,
  /// 끝나지 않았으면 마지막 행이 오늘 뒤, 한 번에 만든 rows 와 같다.
  func expectInvariants(_ timeline: DDayTimeline) {
    let rows = timeline.rows
    #expect(zip(rows, rows.dropFirst()).allSatisfy { $0.day < $1.day })
    #expect(rows.allSatisfy { (timeline.start ... timeline.end).contains($0.day) })
    #expect(rows.filter(\.isToday).map(\.day) == [timeline.today])
    #expect(rows.allSatisfy { $0.daysFromToday == $0.day.days(from: timeline.today) })
    #expect(timeline.isFinished || (rows.last?.daysFromToday ?? 0) > 0)
    #expect(rows == DDayTimeline.rows(
      of: timeline.schedule,
      in: timeline.start ... timeline.end,
      today: timeline.today,
      filter: timeline.filter
    ))
  }

  // MARK: - 계산 불가

  @Test(
    "날짜를 구할 수 없으면(음력 표 밖·그해 없는 음력 날짜) nil",
    arguments: [
      LunarDate(year: 2051, month: 1, day: 1),
      LunarDate(year: 2026, month: 6, day: 1, isLeapMonth: true),
    ]
  )
  func unavailableDate(lunar: LunarDate) {
    #expect(DDayTimeline(schedule: DDaySchedule(date: .lunar(lunar)), today: self.today, filter: .all) == nil)
    #expect(DDayTimeline(
      schedule: DDaySchedule(date: .lunar(lunar), repeatRule: .yearly),
      today: self.today,
      filter: .all
    ) == nil)
  }

  // MARK: - D-day

  @Test("D-day·반복 없음·미래: 오늘 → 목표일 → 100일 → 200일 → 300일 → 1주년")
  func nonRepeatingFutureTarget() throws {
    let today = self.day(2026, 11, 26)
    let target = self.day(2026, 12, 10)
    let timeline = try self.timeline(self.solar(2026, 12, 10), today: today)
    #expect(timeline.start == today)
    #expect(try Array(timeline.rows.prefix(6)) == [
      DDayTimelineRow(day: today, mark: nil, daysFromToday: 0),
      DDayTimelineRow(day: target, mark: .target, daysFromToday: 14),
      DDayTimelineRow(day: self.after(target, 100), mark: .milestone(.hundredDays(100)), daysFromToday: 114),
      DDayTimelineRow(day: self.after(target, 200), mark: .milestone(.hundredDays(200)), daysFromToday: 214),
      DDayTimelineRow(day: self.after(target, 300), mark: .milestone(.hundredDays(300)), daysFromToday: 314),
      DDayTimelineRow(day: self.day(2027, 12, 10), mark: .milestone(.years(1)), daysFromToday: 379),
    ])
    self.expectInvariants(timeline)
  }

  @Test("D-day·반복 없음·지남: 첫 행이 목표일(지난 값), 그 뒤에 오늘 행")
  func nonRepeatingPastTarget() throws {
    let target = self.day(2025, 3, 10)
    let timeline = try self.timeline(self.solar(2025, 3, 10))
    #expect(timeline.start == target)
    #expect(timeline.rows.first == DDayTimelineRow(day: target, mark: .target, daysFromToday: -632))
    #expect(timeline.rows.first { $0.day == self.today } == DDayTimelineRow(
      day: self.today,
      mark: nil,
      daysFromToday: 0
    ))
    self.expectInvariants(timeline)
  }

  @Test("D-day·매년(양력): 처음 날짜만 목표일, 그 뒤 해마다 목표일은 N주년, 100일 단위는 처음 날짜부터")
  func yearlySolarTarget() throws {
    let first = self.day(2024, 5, 10)
    let timeline = try self.timeline(self.solar(2024, 5, 10, .yearly))
    #expect(timeline.rows.first == DDayTimelineRow(
      day: first,
      mark: .target,
      daysFromToday: first.days(from: self.today)
    ))
    #expect(timeline.rows.filter { $0.mark == .target }.map(\.day) == [first])
    let years = timeline.rows.compactMap { row -> CalendarDay? in
      guard case .milestone(.years) = row.mark else { return nil }
      return row.day
    }
    let expected = (2025 ... timeline.end.year).map { self.day($0, 5, 10) }.filter { $0 <= timeline.end }
    #expect(years == expected)
    #expect(timeline.rows.first { $0.day == self.day(2025, 5, 10) }?.mark == .milestone(.years(1)))
    #expect(timeline.rows
      .contains { $0.day == (try? self.after(first, 100)) && $0.mark == .milestone(.hundredDays(100)) })
    self.expectInvariants(timeline)
  }

  @Test("D-day·매년·처음 날짜가 미래: 첫 행은 오늘, 둘째가 처음 날짜")
  func yearlyFutureFirstDate() throws {
    let timeline = try self.timeline(self.solar(2030, 5, 10, .yearly))
    #expect(timeline.start == self.today)
    #expect(timeline.rows.first == DDayTimelineRow(day: self.today, mark: nil, daysFromToday: 0))
    #expect(timeline.rows.dropFirst().first?.day == self.day(2030, 5, 10))
    #expect(timeline.rows.dropFirst().first?.mark == .target)
    self.expectInvariants(timeline)
  }

  @Test("음력 매년 D-day: 처음 날짜만 목표일, N주년은 음력 표 끝(2050)까지, 그 뒤 묶음에도 100일 단위는 이어진다")
  func yearlyLunarPastTableEnd() throws {
    var timeline = try self.timeline(DDaySchedule(
      date: .lunar(LunarDate(year: 2000, month: 8, day: 15)),
      repeatRule: .yearly
    ))
    while timeline.end.year < 2060 {
      let count = timeline.rows.count
      timeline.appendPage()
      #expect(timeline.rows.count > count)
    }
    #expect(timeline.rows.filter { $0.mark == .target }.map(\.day.year) == [2000])
    let anniversaryYears = timeline.rows.compactMap { row -> Int? in
      guard case .milestone(.years) = row.mark else { return nil }
      return row.day.year
    }
    #expect(anniversaryYears.max() == 2050)
    let afterTable = timeline.rows.filter { $0.day.year >= 2052 }
    #expect(!afterTable.isEmpty)
    #expect(afterTable.allSatisfy {
      if case .milestone(.hundredDays) = $0.mark {
        return true
      }
      return false
    })
    self.expectInvariants(timeline)
  }

  // MARK: - D+·1일째

  @Test("D+·1일째: 시작일, 100일 단위(1일째는 +99일), N주년", arguments: [CountingStyle.dPlus, .dayOne])
  func startMilestones(style: CountingStyle) throws {
    let start = self.day(2025, 1, 1)
    let timeline = try self.timeline(self.solar(2025, 1, 1, .none, style))
    let hundredth = try self.after(start, style == .dayOne ? 99 : 100)
    #expect(timeline.rows.first == DDayTimelineRow(
      day: start,
      mark: .start,
      daysFromToday: start.days(from: self.today)
    ))
    #expect(timeline.rows.dropFirst().first?.day == hundredth)
    #expect(timeline.rows.dropFirst().first?.mark == .milestone(.hundredDays(100)))
    #expect(timeline.rows.first { $0.day == self.day(2026, 1, 1) }?.mark == .milestone(.years(1)))
    self.expectInvariants(timeline)
  }

  @Test("D+·1일째 시작일이 미래: 오늘 → 시작일 → …", arguments: [CountingStyle.dPlus, .dayOne])
  func futureStart(style: CountingStyle) throws {
    let start = self.day(2027, 1, 1)
    let timeline = try self.timeline(self.solar(2027, 1, 1, .none, style))
    #expect(Array(timeline.rows.prefix(2)) == [
      DDayTimelineRow(day: self.today, mark: nil, daysFromToday: 0),
      DDayTimelineRow(day: start, mark: .start, daysFromToday: 30),
    ])
    self.expectInvariants(timeline)
  }

  // MARK: - 오늘과 겹침

  @Test(
    "디데이 날짜 = 오늘: 한 행에 그 표시와 오늘",
    arguments: [(CountingStyle.dDay, DDayCalendarMark.target), (.dPlus, .start), (.dayOne, .start)]
  )
  func dDayDateIsToday(style: CountingStyle, mark: DDayCalendarMark) throws {
    let timeline = try self.timeline(self.solar(2026, 12, 2, .none, style))
    #expect(timeline.start == self.today)
    #expect(timeline.rows.first == DDayTimelineRow(day: self.today, mark: mark, daysFromToday: 0))
    #expect(timeline.rows.first?.isToday == true)
    #expect(timeline.rows.count { $0.day == self.today } == 1)
    self.expectInvariants(timeline)
  }

  @Test("오늘이 기념일이면 그 행에 오늘 표시, 오늘만 있는 행은 없다")
  func todayIsMilestone() throws {
    let timeline = try self.timeline(self.solar(2025, 12, 2, .none, .dPlus))
    let todayRows = timeline.rows.filter { $0.day == self.today }
    #expect(todayRows == [DDayTimelineRow(day: self.today, mark: .milestone(.years(1)), daysFromToday: 0)])
    #expect(!timeline.rows.contains { $0.mark == nil })
    self.expectInvariants(timeline)
  }

  @Test("같은 날 N주년과 100일 단위는 N주년 하나: 2004-03-01 D+ → 2027-03-01 은 23주년")
  func anniversaryWinsOverHundredDays() throws {
    let timeline = try self.timeline(self.solar(2004, 3, 1, .none, .dPlus))
    let rows = timeline.rows.filter { $0.day == self.day(2027, 3, 1) }
    #expect(rows.map(\.mark) == [.milestone(.years(23))])
    self.expectInvariants(timeline)
  }

  @Test("2/29 시작 D+: 평년 N주년은 2/28, 윤년은 2/29")
  func leapDayStart() throws {
    let timeline = try self.timeline(self.solar(2024, 2, 29, .none, .dPlus))
    #expect(timeline.rows.first { $0.day == self.day(2025, 2, 28) }?.mark == .milestone(.years(1)))
    #expect(timeline.rows.first { $0.day == self.day(2028, 2, 29) }?.mark == .milestone(.years(4)))
    self.expectInvariants(timeline)
  }

  @Test("daysFromToday: 지난 행 음수, 오늘 0, 다가올 행 양수")
  func daysFromToday() throws {
    let timeline = try self.timeline(self.solar(2026, 12, 25))
    #expect(timeline.rows.first { $0.day == self.today }?.daysFromToday == 0)
    #expect(timeline.rows.first { $0.day == self.day(2026, 12, 25) }?.daysFromToday == 23)
    let past = try self.timeline(self.solar(2026, 11, 2))
    #expect(past.rows.first?.daysFromToday == -30)
    #expect(past.rows.first?.isToday == false)
  }
}

extension DDayTimelineTests {
  // MARK: - highlight

  @Test("highlight: 오늘이 기념일이면 오늘 행 (D+ 시작 오늘−100, 1일째 시작 오늘−99 → 오늘이 100일)")
  func highlightTodayIsMilestone() throws {
    for (offset, style) in [(-100, CountingStyle.dPlus), (-99, .dayOne)] {
      let start = try self.after(self.today, offset)
      let timeline = try self.timeline(DDaySchedule(date: .solar(start), countingStyle: style))
      #expect(timeline.highlight == DDayTimelineRow(
        day: self.today,
        mark: .milestone(.hundredDays(100)),
        daysFromToday: 0
      ))
    }
  }

  @Test("highlight: 오늘만 있는 행이면 다음 기념일 (2025-01-02 D+ → 2026-12-03 700일)")
  func highlightNextMilestone() throws {
    let timeline = try self.timeline(self.solar(2025, 1, 2, .none, .dPlus))
    #expect(timeline.rows.first { $0.isToday }?.mark == nil)
    #expect(timeline.highlight == DDayTimelineRow(
      day: self.day(2026, 12, 3),
      mark: .milestone(.hundredDays(700)),
      daysFromToday: 1
    ))
    #expect(timeline.highlight == timeline.rows.first { $0.daysFromToday > 0 })
  }

  @Test("highlight: D-day 목표가 미래면 목표일 행")
  func highlightFutureTarget() throws {
    let timeline = try self.timeline(self.solar(2026, 12, 25))
    #expect(timeline.highlight == DDayTimelineRow(day: self.day(2026, 12, 25), mark: .target, daysFromToday: 23))
  }

  @Test("highlight: 9999 끝이라 오늘 뒤 행이 없으면 nil")
  func highlightNilAtEnd() throws {
    let timeline = try self.timeline(
      self.solar(9999, 12, 1, .none, .dPlus),
      today: self.day(9999, 12, 30)
    )
    #expect(timeline.isFinished)
    #expect(!timeline.rows.contains { $0.daysFromToday > 0 })
    #expect(timeline.highlight == nil)
  }

  @Test("highlight: 덧붙인 뒤에도 같다")
  func highlightUnchangedByAppend() throws {
    var timeline = try self.timeline(self.solar(2025, 1, 2, .none, .dPlus))
    let before = timeline.highlight
    timeline.appendPage()
    #expect(timeline.highlight == before)
    #expect(before != nil)
  }
}
