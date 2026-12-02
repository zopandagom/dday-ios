import Foundation
import Testing
@testable import Core

/// 범주 적용(`ReminderCategory.isApplicable`)과 하루 하나 규칙.
struct NotificationPlannerCategoryTests {
  private let today = CalendarDay(unchecked: 2026, 11, 26)
  private let idA = UUID(uuidString: "00000000-0000-0000-0000-00000000000A") ?? UUID()
  private let idB = UUID(uuidString: "00000000-0000-0000-0000-00000000000B") ?? UUID()

  private func time(_ hour: Int) throws -> TimeOfDay {
    try #require(TimeOfDay(hour: hour, minute: 0))
  }

  /// 연·100일 단위를 켜면 디데이 알림과 같은 날짜를 쓰는 소스.
  private func source(
    _ id: UUID,
    _ date: DDayDate,
    repeatRule: RepeatRule = .none,
    style: CountingStyle = .dDay,
    daysBefore: [Int] = [7, 2, 0],
    hundred: Bool = false,
    years: Bool = false
  ) -> ReminderSource {
    self.source(
      id,
      date,
      repeatRule: repeatRule,
      style: style,
      dDay: daysBefore,
      anniversary: years ? daysBefore : [],
      hundredDays: hundred ? daysBefore : []
    )
  }

  /// 범주마다 며칠 전을 따로 주는 소스.
  private func source(
    _ id: UUID,
    _ date: DDayDate,
    repeatRule: RepeatRule = .none,
    style: CountingStyle = .dDay,
    dDay: [Int],
    anniversary: [Int],
    hundredDays: [Int]
  ) -> ReminderSource {
    ReminderSource(
      dDayID: id,
      schedule: DDaySchedule(date: date, repeatRule: repeatRule, countingStyle: style),
      time: .defaultReminderTime,
      dDayDaysBefore: dDay,
      anniversaryDaysBefore: anniversary,
      hundredDayDaysBefore: hundredDays
    )
  }

  @Test("D-day 방식도 연·100일 단위를 켜면 목표일부터 센 N주년·D+100 에 알린다")
  func dDayStyleMilestones() throws {
    // 2026-08-18 부터 오늘(2026-11-26)이 100일째(D+100)
    let date = DDayDate.solar(CalendarDay(unchecked: 2026, 8, 18))
    let off = try NotificationPlanner.plan(
      [self.source(self.idA, date, daysBefore: [0])],
      today: self.today,
      now: self.time(8)
    )
    #expect(off.isEmpty)
    let once = try NotificationPlanner.plan(
      [self.source(self.idA, date, daysBefore: [0], hundred: true, years: true)],
      today: self.today,
      now: self.time(8)
    )
    #expect(once.map(\.day) == [
      CalendarDay(unchecked: 2026, 11, 26), CalendarDay(unchecked: 2027, 3, 6),
      CalendarDay(unchecked: 2027, 8, 18), CalendarDay(unchecked: 2028, 8, 18),
    ])
    #expect(once.map(\.milestone) == [.hundredDays(100), .hundredDays(200), .years(1), .years(2)])
    #expect(once.first?.messageKind(countingStyle: .dDay) == .daysSince(100, daysBefore: 0))

    // 매년 반복은 연 단위가 없고, 100일 단위는 처음 날짜부터 센다.
    let yearly = try NotificationPlanner.plan(
      [self.source(self.idA, date, repeatRule: .yearly, daysBefore: [0], hundred: true, years: true)],
      today: self.today,
      now: self.time(8)
    )
    #expect(yearly.map(\.day) == [
      CalendarDay(unchecked: 2026, 11, 26), CalendarDay(unchecked: 2027, 3, 6),
      CalendarDay(unchecked: 2027, 8, 18), CalendarDay(unchecked: 2028, 8, 18),
    ])
    #expect(yearly.map(\.milestone) == [.hundredDays(100), .hundredDays(200), nil, nil])
  }

  @Test("적용되지 않는 범주의 날짜는 넘겨도 예약하지 않는다")
  func inapplicableCategoriesAreSkipped() throws {
    let all = [0, 2, 7, 30]
    let sources = [
      // 지난 반복 없음 D-day 의 디데이 알림
      self.source(self.idA, .solar(CalendarDay(unchecked: 2026, 11, 1)), dDay: all, anniversary: [], hundredDays: []),
      // 매년 D-day 의 연 단위
      self.source(
        self.idA,
        .solar(CalendarDay(unchecked: 2020, 12, 25)),
        repeatRule: .yearly,
        dDay: [],
        anniversary: all,
        hundredDays: []
      ),
      // 시작일이 지난 D+ 의 디데이 알림 (저장된 매년 반복은 보지 않는다)
      self.source(
        self.idB,
        .solar(CalendarDay(unchecked: 2020, 12, 25)),
        repeatRule: .yearly,
        style: .dPlus,
        dDay: all,
        anniversary: [],
        hundredDays: []
      ),
    ]
    let plan = try NotificationPlanner.plan(sources, today: self.today, now: self.time(8), limit: .max)
    #expect(plan.isEmpty)
  }

  @Test("같은 디데이의 같은 알림 날짜는 하나: N일 전이 작은 것, 같으면 주년 → 디데이 → 100일")
  func onePerDayPrefersSmallerDaysBeforeThenCategory() throws {
    // 2025-03-01 시작 D+: 700일(2027-01-30) 당일 = 2주년(2027-03-01) 30일 전 → 100일 단위 당일이 남는다.
    let differentN = try NotificationPlanner.plan(
      [self.source(
        self.idA,
        .solar(CalendarDay(unchecked: 2025, 3, 1)),
        style: .dPlus,
        dDay: [],
        anniversary: [30],
        hundredDays: [0]
      )],
      today: self.today,
      now: self.time(8)
    )
    #expect(differentN.map(\.day) == [
      CalendarDay(unchecked: 2027, 1, 30), CalendarDay(unchecked: 2027, 5, 10), CalendarDay(unchecked: 2028, 1, 31),
    ])
    #expect(differentN.map(\.milestone) == [.hundredDays(700), .hundredDays(800), .years(3)])
    #expect(differentN.map(\.daysBefore) == [0, 0, 30])

    // 1992-03-01 시작 D+: 2015-03-01 이 23주년이자 8400일, 둘 다 당일 → 주년이 남는다.
    let sameN = try NotificationPlanner.plan(
      [self.source(
        self.idA,
        .solar(CalendarDay(unchecked: 1992, 3, 1)),
        style: .dPlus,
        dDay: [0],
        anniversary: [0],
        hundredDays: [0]
      )],
      today: CalendarDay(unchecked: 2015, 2, 20),
      now: self.time(8)
    )
    #expect(sameN.map(\.day) == [
      CalendarDay(unchecked: 2015, 3, 1), CalendarDay(unchecked: 2015, 6, 9), CalendarDay(unchecked: 2016, 3, 1),
    ])
    #expect(sameN.map(\.milestone) == [.years(23), .hundredDays(8500), .years(24)])
  }

  @Test("매년 반복 D-day 의 디데이 알림과 100일 단위가 같은 날이면 N 작은 것, 같은 N 이면 디데이가 남는다")
  func yearlyDDayAndHundredDaysOnSameDay() throws {
    // (a) 2024-12-30 생: 다음 생일 2026-12-30 의 30일 전(2026-11-30) = 700일 당일 → 100일 단위(N=0)
    let smallerN = try NotificationPlanner.plan(
      [self.source(
        self.idA,
        .solar(CalendarDay(unchecked: 2024, 12, 30)),
        repeatRule: .yearly,
        dDay: [30],
        anniversary: [],
        hundredDays: [0]
      )],
      today: self.today,
      now: self.time(8)
    )
    #expect(smallerN.map(\.day) == [
      CalendarDay(unchecked: 2026, 11, 30), CalendarDay(unchecked: 2027, 3, 10), CalendarDay(unchecked: 2027, 11, 30),
    ])
    #expect(smallerN.map(\.milestone) == [.hundredDays(700), .hundredDays(800), nil])
    #expect(smallerN.map(\.daysBefore) == [0, 0, 30])

    // (b) 2004-03-01 생: 다음 생일 2027-03-01 = 8400일, 둘 다 당일 → 디데이(목표일 문구)
    let sameN = try NotificationPlanner.plan(
      [self.source(
        self.idA,
        .solar(CalendarDay(unchecked: 2004, 3, 1)),
        repeatRule: .yearly,
        dDay: [0],
        anniversary: [],
        hundredDays: [0]
      )],
      today: self.today,
      now: self.time(8)
    )
    #expect(sameN.map(\.day) == [
      CalendarDay(unchecked: 2027, 3, 1), CalendarDay(unchecked: 2027, 6, 9), CalendarDay(unchecked: 2028, 3, 1),
    ])
    #expect(sameN.map(\.milestone) == [nil, .hundredDays(8500), nil])
    #expect(sameN.first?.messageKind(countingStyle: .dDay) == .target(daysBefore: 0))
  }

  @Test("하루 하나 규칙은 60개 자르기 전에 적용된다")
  func onePerDayBeforeLimit() throws {
    // 1992-03-01 시작 D+ 30개: 2015-03-01 에 23주년·8400일이 겹친다. 겹친 후보가 한도를 차지하지 않는다.
    let sources = (0 ..< 30).map { _ in
      self.source(
        UUID(),
        .solar(CalendarDay(unchecked: 1992, 3, 1)),
        style: .dPlus,
        daysBefore: [0],
        hundred: true,
        years: true
      )
    }
    let plan = try NotificationPlanner.plan(sources, today: CalendarDay(unchecked: 2015, 2, 20), now: self.time(8))
    #expect(plan.count == NotificationPlanner.maximumCount)
    #expect(plan.prefix(30).allSatisfy { $0.day == CalendarDay(unchecked: 2015, 3, 1) && $0.milestone == .years(23) })
    #expect(plan.suffix(30).allSatisfy { $0.day == CalendarDay(unchecked: 2015, 6, 9) })
  }

  @Test("다른 디데이끼리는 같은 날이어도 둘 다 남는다")
  func differentDDaysOnSameDayAreKept() throws {
    let date = DDayDate.solar(CalendarDay(unchecked: 2026, 12, 25))
    let plan = try NotificationPlanner.plan(
      [self.source(self.idA, date, daysBefore: [0]), self.source(self.idB, date, daysBefore: [0])],
      today: self.today,
      now: self.time(8)
    )
    #expect(plan.map(\.dDayID) == [self.idA, self.idB])
    #expect(plan.allSatisfy { $0.day == CalendarDay(unchecked: 2026, 12, 25) })
  }
}
