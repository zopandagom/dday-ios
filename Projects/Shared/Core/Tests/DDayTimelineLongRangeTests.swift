import Testing
@testable import Core

extension DDayTimelineTests {
  // MARK: - 아주 먼 과거·먼 미래

  @Test("아주 먼 과거(1900-01-31 매년): 첫 행 1900-01-31 목표일, 다음 해부터 N주년, 오늘 행 있음, 지난 행은 처음에 전부(약 590)")
  func farPast() throws {
    let first = self.day(1900, 1, 31)
    let timeline = try self.timeline(self.solar(1900, 1, 31, .yearly))
    #expect(timeline.start == first)
    #expect(timeline.rows.first?.day == first)
    #expect(timeline.rows.first?.mark == .target)
    #expect(timeline.rows.first { $0.day == self.day(1901, 1, 31) }?.mark == .milestone(.years(1)))
    #expect(timeline.rows.count { $0.mark == .target } == 1)
    #expect(timeline.rows.contains { $0.isToday })
    let pastCount = timeline.rows.count { $0.daysFromToday < 0 }
    #expect((500 ..< 700).contains(pastCount))
    self.expectInvariants(timeline)
  }

  @Test(
    "디데이 날짜가 10년 넘게 미래(2050-12-31)여도 처음부터 오늘 다음 행이 디데이 날짜다",
    arguments: [
      (RepeatRule.none, CountingStyle.dDay, DDayCalendarMark.target),
      (.none, .dPlus, .start),
      (.none, .dayOne, .start),
    ]
  )
  func farFutureDate(repeatRule: RepeatRule, style: CountingStyle, mark: DDayCalendarMark) throws {
    let date = self.day(2050, 12, 31)
    let timeline = try self.timeline(self.solar(2050, 12, 31, repeatRule, style))
    #expect(timeline.end >= date)
    #expect(Array(timeline.rows.prefix(2)) == [
      DDayTimelineRow(day: self.today, mark: nil, daysFromToday: 0),
      DDayTimelineRow(day: date, mark: mark, daysFromToday: date.days(from: self.today)),
    ])
    self.expectInvariants(timeline)
  }

  @Test("매년 D-day 처음 날짜가 10년 넘게 미래(2050-06-01): 둘째 행이 처음 날짜")
  func farFutureYearlyFirstDate() throws {
    let timeline = try self.timeline(self.solar(2050, 6, 1, .yearly))
    #expect(timeline.rows.dropFirst().first?.day == self.day(2050, 6, 1))
    #expect(timeline.rows.dropFirst().first?.mark == .target)
    self.expectInvariants(timeline)
  }

  @Test("끝 근처(오늘 9995년): end 9999-12-31, isFinished, appendPage 무변화, shouldAppendPage false")
  func nearLastDay() throws {
    let timeline = try self.timeline(self.solar(9990, 1, 1, .none, .dPlus), today: self.day(9995, 6, 1))
    #expect(timeline.end == self.day(9999, 12, 31))
    #expect(timeline.isFinished)
    var appended = timeline
    appended.appendPage()
    #expect(appended == timeline)
    #expect(timeline.rows.allSatisfy { !timeline.shouldAppendPage(whenRowAppears: $0.day) })
    self.expectInvariants(timeline)
  }

  @Test("9999 끝: 마지막 행 뒤 구간이 비어도 덧붙이기는 isFinished 에서 멈춘다, 한 번마다 행이 늘거나 끝난다")
  func appendStopsAtLastDay() throws {
    var timeline = try self.timeline(self.solar(9990, 1, 1, .none, .dPlus), today: self.day(9990, 1, 2))
    #expect(!timeline.isFinished)
    var calls = 0
    while !timeline.isFinished, calls < 10 {
      let count = timeline.rows.count
      timeline.appendPage()
      #expect(timeline.rows.count > count || timeline.isFinished)
      calls += 1
    }
    #expect(timeline.isFinished)
    #expect(timeline.end == self.day(9999, 12, 31))
    self.expectInvariants(timeline)
  }

  // MARK: - 덧붙이기

  @Test("appendPage: end 가 3650일 늘고, 두 번 덧붙인 rows 는 한 번에 만든 rows 와 같다")
  func appendPage() throws {
    let initial = try self.timeline(self.solar(2020, 5, 10, .none, .dPlus))
    #expect(try initial.end == (self.after(self.today, DDayTimeline.pageLength - 1)))
    var timeline = initial
    timeline.appendPage()
    #expect(try timeline.end == (self.after(initial.end, DDayTimeline.pageLength)))
    #expect(timeline.rows.count > initial.rows.count)
    #expect(Array(timeline.rows.prefix(initial.rows.count)) == initial.rows)
    timeline.appendPage()
    #expect(try timeline.end == (self.after(initial.end, 2 * DDayTimeline.pageLength)))
    #expect(timeline.rows == DDayTimeline.rows(
      of: timeline.schedule,
      in: timeline.start ... timeline.end,
      today: self.today,
      filter: .all
    ))
    self.expectInvariants(timeline)
  }

  @Test("shouldAppendPage: 마지막 10행 안이면 true, 그 밖이면 false")
  func shouldAppendPage() throws {
    let timeline = try self.timeline(self.solar(2020, 5, 10, .none, .dPlus))
    let rows = timeline.rows
    #expect(rows.count > DDayTimeline.prefetchDistance + 1)
    #expect(timeline.shouldAppendPage(whenRowAppears: rows[rows.count - 1].day))
    #expect(timeline.shouldAppendPage(whenRowAppears: rows[rows.count - DDayTimeline.prefetchDistance].day))
    #expect(!timeline.shouldAppendPage(whenRowAppears: rows[rows.count - DDayTimeline.prefetchDistance - 1].day))
    #expect(!timeline.shouldAppendPage(whenRowAppears: rows[0].day))
  }

  @Test("extendingThrough: 오늘을 바꿔 다시 만들어도 덮은 끝이 줄지 않는다, 더 짧으면 기본 끝")
  func extendingThrough() throws {
    let schedule = self.solar(2020, 5, 10, .none, .dPlus)
    var timeline = try self.timeline(schedule)
    timeline.appendPage()
    timeline.appendPage()
    let tomorrow = try self.after(self.today, 1)
    let rebuilt = try #require(DDayTimeline(
      schedule: schedule,
      today: tomorrow,
      filter: .all,
      extendingThrough: timeline.end
    ))
    #expect(rebuilt.today == tomorrow)
    #expect(rebuilt.end == timeline.end)
    #expect(rebuilt.rows.filter(\.isToday).map(\.day) == [tomorrow])
    self.expectInvariants(rebuilt)
    let shorter = try #require(DDayTimeline(
      schedule: schedule,
      today: tomorrow,
      filter: .all,
      extendingThrough: self.today
    ))
    #expect(try shorter.end == (self.after(tomorrow, DDayTimeline.pageLength - 1)))
  }

  // MARK: - 불변식

  private static let invariantSchedules: [DDaySchedule] = {
    let dates: [DDayDate] = [
      .solar(CalendarDay(unchecked: 2020, 5, 10)),
      .solar(CalendarDay(unchecked: 2030, 5, 10)),
      .solar(CalendarDay(unchecked: 2050, 12, 31)),
      .solar(CalendarDay(unchecked: 1900, 1, 31)),
      .lunar(LunarDate(year: 2020, month: 8, day: 15)),
      .lunar(LunarDate(year: 2040, month: 1, day: 1)),
    ]
    return dates.flatMap { date in
      RepeatRule.allCases.flatMap { repeatRule in
        CountingStyle.allCases.map { DDaySchedule(date: date, repeatRule: repeatRule, countingStyle: $0) }
      }
    }
  }()

  @Test("불변식: init 과 appendPage 몇 번 뒤에도 유지된다", arguments: Self.invariantSchedules)
  func invariants(schedule: DDaySchedule) throws {
    var timeline = try self.timeline(schedule)
    self.expectInvariants(timeline)
    for _ in 0 ..< 3 {
      let count = timeline.rows.count
      timeline.appendPage()
      #expect(timeline.rows.count > count || timeline.isFinished)
      self.expectInvariants(timeline)
    }
  }
}
