import Foundation
import Testing
@testable import Core

/// D-day 당일을 1일로 세기 (`DDaySchedule.includesStartDay`).
struct DDayIncludesStartDayTests {
  /// 디데이 날짜. +99 = 2026-11-25, +100 = 2026-11-26, +199 = 2027-03-05.
  private let start = CalendarDay(unchecked: 2026, 8, 18)

  private func day(_ year: Int, _ month: Int, _ day: Int) -> CalendarDay {
    CalendarDay(unchecked: year, month, day)
  }

  private func dDay(
    _ date: DDayDate? = nil,
    repeatRule: RepeatRule = .none,
    includesStartDay: Bool = true
  ) -> DDaySchedule {
    DDaySchedule(
      date: date ?? .solar(self.start),
      repeatRule: repeatRule,
      countingStyle: .dDay,
      includesStartDay: includesStartDay
    )
  }

  // MARK: - 정규화

  @Test("D-day 방식이 아니면 늘 false 로 정규화하고, 기본값은 false")
  func normalizesToDDayOnly() {
    let date = DDayDate.solar(self.start)
    #expect(DDaySchedule(date: date).includesStartDay == false)
    #expect(DDaySchedule(date: date, countingStyle: .dDay, includesStartDay: true).includesStartDay)
    #expect(DDaySchedule(date: date, countingStyle: .dPlus, includesStartDay: true).includesStartDay == false)
    #expect(DDaySchedule(date: date, countingStyle: .dayOne, includesStartDay: true).includesStartDay == false)
    // 같은 뜻에 두 표현이 없다.
    #expect(
      DDaySchedule(date: date, countingStyle: .dPlus, includesStartDay: true)
        == DDaySchedule(date: date, countingStyle: .dPlus)
    )
  }

  // MARK: - 100일 단위

  @Test("당일 포함 D-day 의 100일 단위는 날짜 + n − 1 일 (1일째와 같은 날)", arguments: [RepeatRule.none, .yearly])
  func hundredDaysShiftByOne(repeatRule: RepeatRule) {
    let schedule = self.dDay(repeatRule: repeatRule)
    let result = DDayCalculator.hundredDayMilestones(of: schedule, onOrAfter: self.start, limit: 2)
    #expect(result == [
      MilestoneDay(milestone: .hundredDays(100), day: self.day(2026, 11, 25)),
      MilestoneDay(milestone: .hundredDays(200), day: self.day(2027, 3, 5)),
    ])
    let dayOne = DDaySchedule(date: .solar(self.start), countingStyle: .dayOne)
    #expect(DDayCalculator.hundredDayMilestones(of: dayOne, onOrAfter: self.start, limit: 2) == result)
  }

  @Test("끄면 지금처럼 날짜 + n 일")
  func hundredDaysWithoutOptionUnchanged() {
    let schedule = self.dDay(includesStartDay: false)
    #expect(DDayCalculator.hundredDayMilestones(of: schedule, onOrAfter: self.start, limit: 1) == [
      MilestoneDay(milestone: .hundredDays(100), day: self.day(2026, 11, 26)),
    ])
  }

  @Test("기준일이 기념일 당일이면 포함하고, 다음 날이면 200 부터")
  func hundredDaysOnOrAfterDay() {
    let schedule = self.dDay()
    #expect(DDayCalculator.hundredDayMilestones(of: schedule, onOrAfter: self.day(2026, 11, 25), limit: 1) == [
      MilestoneDay(milestone: .hundredDays(100), day: self.day(2026, 11, 25)),
    ])
    #expect(DDayCalculator.hundredDayMilestones(of: schedule, onOrAfter: self.day(2026, 11, 26), limit: 1) == [
      MilestoneDay(milestone: .hundredDays(200), day: self.day(2027, 3, 5)),
    ])
  }

  @Test("음력 날짜는 양력으로 바꾼 시작일 + 99")
  func lunarHundredDays() throws {
    let lunar = LunarDate(year: 2025, month: 6, day: 1, isLeapMonth: true)
    let solarStart = try #require(KoreanLunarCalendar.solarDay(from: lunar))
    let expected = try #require(solarStart.adding(days: 99))
    let schedule = self.dDay(.lunar(lunar))
    #expect(DDayCalculator.hundredDayMilestones(of: schedule, onOrAfter: solarStart, limit: 1) == [
      MilestoneDay(milestone: .hundredDays(100), day: expected),
    ])
  }

  // MARK: - 카드 카운트

  @Test(
    "반복 없음·당일 포함: 전 D-3, 당일 D-DAY, 다음 날 D+2, 10일 뒤 D+11. 그룹·정렬 키는 끈 것과 같다",
    arguments: [
      (CalendarDay(unchecked: 2026, 8, 15), DDayListGroup.upcoming, DDayCountLabel.daysLeft(3)),
      (CalendarDay(unchecked: 2026, 8, 18), .upcoming, .dDay),
      (CalendarDay(unchecked: 2026, 8, 19), .passed, .daysPassed(2)),
      (CalendarDay(unchecked: 2026, 8, 28), .passed, .daysPassed(11)),
    ]
  )
  func statusOfNonRepeating(today: CalendarDay, group: DDayListGroup, label: DDayCountLabel) {
    let status = DDayStatus(schedule: self.dDay(), today: today)
    let disabled = DDayStatus(schedule: self.dDay(includesStartDay: false), today: today)
    #expect(status.group == group)
    #expect(status.label == label)
    #expect(status.sortKey == disabled.sortKey)
    #expect(status.date == disabled.date)
    #expect(status.elapsed == nil)
  }

  @Test("매년 반복·당일 포함은 카드가 끈 것과 같다 (기준 날짜가 늘 오늘 이후)")
  func statusOfYearlyUnchanged() {
    let date = DDayDate.solar(self.day(2020, 8, 18))
    for today in [self.day(2026, 8, 15), self.day(2026, 8, 18), self.day(2026, 8, 19)] {
      let enabled = DDayStatus(schedule: self.dDay(date, repeatRule: .yearly), today: today)
      let disabled = DDayStatus(schedule: self.dDay(date, repeatRule: .yearly, includesStartDay: false), today: today)
      #expect(enabled == disabled)
    }
  }

  @Test("목록 순서는 끈 것과 같다")
  func listOrderUnchanged() {
    let today = self.day(2026, 8, 25)
    let schedules = [
      self.dDay(.solar(self.day(2026, 8, 20))),
      DDaySchedule(date: .solar(self.day(2026, 8, 22))),
      self.dDay(.solar(self.day(2026, 8, 24))),
      DDaySchedule(date: .solar(self.day(2026, 8, 23))),
    ]
    let order = DDayListOrder.entries(Array(schedules.indices), today: today) { schedules[$0] }
      .map(\.item)
    let offOrder = DDayListOrder.entries(Array(schedules.indices), today: today) {
      DDaySchedule(date: schedules[$0].date)
    }.map(\.item)
    #expect(order == offOrder)
    #expect(order == [2, 3, 1, 0])
  }

  @Test("dayCount 는 카운트 라벨에서 되돌린 값과 같다: 지난 날 −2, 당일 0, 전 3")
  func dayCountMatchesLabel() {
    let schedule = self.dDay()
    #expect(DDayCalculator.dayCount(of: schedule, today: self.day(2026, 8, 19)) == -2)
    #expect(DDayCalculator.dayCount(of: schedule, today: self.day(2026, 8, 18)) == 0)
    #expect(DDayCalculator.dayCount(of: schedule, today: self.day(2026, 8, 15)) == 3)
    // 매년 반복은 늘 0 이상이라 그대로.
    let yearly = self.dDay(.solar(self.day(2020, 8, 18)), repeatRule: .yearly)
    #expect(DDayCalculator.dayCount(of: yearly, today: self.day(2026, 8, 19)) == 364)
  }

  // MARK: - 달력·기념일 목록·알림

  @Test("달력: 100일 점은 날짜 + 99, 디데이 날짜는 그대로")
  func calendarDays() {
    let days = DDayCalculator.calendarDays(
      of: self.dDay(),
      in: self.day(2026, 8, 1) ... self.day(2026, 11, 30),
      showsAnniversaries: false,
      showsHundredDays: true,
      today: self.day(2026, 8, 1)
    )
    #expect(days == [
      DDayCalendarDay(mark: .target, day: self.start),
      DDayCalendarDay(mark: .milestone(.hundredDays(100)), day: self.day(2026, 11, 25)),
    ])
  }

  @Test("기념일 목록: 100일 행은 날짜 + 99, 1주년은 날짜와 같은 월일")
  func timelineRows() throws {
    let timeline = try #require(DDayTimeline(schedule: self.dDay(), today: self.day(2026, 12, 2), filter: .all))
    let marks = Dictionary(uniqueKeysWithValues: timeline.rows.map { ($0.day, $0.mark) })
    #expect(marks[self.day(2026, 11, 25)] == .some(.milestone(.hundredDays(100))))
    #expect(marks[self.day(2026, 11, 26)] == nil)
    #expect(marks[self.day(2027, 3, 5)] == .some(.milestone(.hundredDays(200))))
    #expect(marks[self.day(2027, 8, 18)] == .some(.milestone(.years(1))))
    #expect(marks[self.start] == .some(.target))
  }

  @Test("알림: 100일 단위 당일 알림은 날짜 + 99 이고 문구는 D+100 (daysSince)")
  func notificationPlan() throws {
    let source = try ReminderSource(
      dDayID: UUID(),
      schedule: self.dDay(),
      time: #require(TimeOfDay(hour: 9, minute: 0)),
      dDayDaysBefore: [],
      anniversaryDaysBefore: [],
      hundredDayDaysBefore: [0]
    )
    let plan = try NotificationPlanner.plan(
      [source],
      today: self.day(2026, 11, 20),
      now: #require(TimeOfDay(hour: 0, minute: 0))
    )
    let first = try #require(plan.first)
    #expect(first.eventDay == self.day(2026, 11, 25))
    #expect(first.milestone == .hundredDays(100))
    #expect(first.messageKind(countingStyle: .dDay) == .daysSince(100, daysBefore: 0))
  }
}
