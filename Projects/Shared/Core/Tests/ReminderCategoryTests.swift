import Foundation
import Testing
@testable import Core

struct ReminderCategoryTests {
  private let today = CalendarDay(unchecked: 2026, 11, 26)

  private func schedule(
    _ day: CalendarDay,
    _ repeatRule: RepeatRule = .none,
    _ style: CountingStyle = .dDay
  ) -> DDaySchedule {
    DDaySchedule(date: .solar(day), repeatRule: repeatRule, countingStyle: style)
  }

  private func applicable(_ schedule: DDaySchedule, today: CalendarDay? = nil) -> [ReminderCategory] {
    ReminderCategory.allCases.filter { $0.isApplicable(to: schedule, today: today ?? self.today) }
  }

  @Test("표시 순서는 디데이 → 연 단위 → 100일 단위")
  func order() {
    #expect(ReminderCategory.allCases == [.dDay, .anniversary, .hundredDays])
  }

  @Test(
    "디데이 알림: 반복 없음은 날짜가 오늘 이후(오늘 포함)일 때만, 매년 반복(D-day 방식)은 늘",
    arguments: [(-1, false), (0, true), (1, true)]
  )
  func dDayCategory(offset: Int, expectedWithoutRepeat: Bool) throws {
    let day = try #require(self.today.adding(days: offset))
    for style in CountingStyle.allCases {
      #expect(ReminderCategory.dDay.isApplicable(to: self.schedule(day, .none, style), today: self.today)
        == expectedWithoutRepeat)
    }
    #expect(ReminderCategory.dDay.isApplicable(to: self.schedule(day, .yearly), today: self.today))
  }

  @Test("D+·1일째는 저장된 반복이 매년이어도 반복 없음으로 본다", arguments: [CountingStyle.dPlus, .dayOne])
  func storedYearlyIgnoredForDPlusAndDayOne(style: CountingStyle) {
    let passed = self.schedule(CalendarDay(unchecked: 2020, 12, 25), .yearly, style)
    #expect(self.applicable(passed) == [.anniversary, .hundredDays])
    let upcoming = self.schedule(CalendarDay(unchecked: 2026, 12, 25), .yearly, style)
    #expect(self.applicable(upcoming) == [.dDay, .anniversary, .hundredDays])
  }

  @Test("연 단위: 매년 반복(D-day 방식)이면 없고 그 밖은 있다")
  func anniversaryCategory() {
    for day in [CalendarDay(unchecked: 2020, 12, 25), CalendarDay(unchecked: 2027, 1, 1)] {
      #expect(!ReminderCategory.anniversary.isApplicable(to: self.schedule(day, .yearly), today: self.today))
      #expect(ReminderCategory.anniversary.isApplicable(to: self.schedule(day, .none), today: self.today))
      for style in [CountingStyle.dPlus, .dayOne] {
        for rule in RepeatRule.allCases {
          #expect(ReminderCategory.anniversary.isApplicable(to: self.schedule(day, rule, style), today: self.today))
        }
      }
    }
  }

  @Test("100일 단위: 늘 있다")
  func hundredDaysCategory() {
    for day in [CalendarDay(unchecked: 2020, 12, 25), CalendarDay(unchecked: 2027, 1, 1)] {
      for style in CountingStyle.allCases {
        for rule in RepeatRule.allCases {
          #expect(ReminderCategory.hundredDays.isApplicable(to: self.schedule(day, rule, style), today: self.today))
        }
      }
    }
  }

  @Test("음력은 양력 변환 날짜로 보고, 구할 수 없으면 매년 반복(D-day 방식)이어도 디데이 알림이 없다")
  func lunarDates() {
    // 음력 2027-08-15 = 양력 2027-09-15
    let lunar = DDaySchedule(date: .lunar(LunarDate(year: 2027, month: 8, day: 15)))
    #expect(ReminderCategory.dDay.isApplicable(to: lunar, today: CalendarDay(unchecked: 2027, 9, 15)))
    #expect(!ReminderCategory.dDay.isApplicable(to: lunar, today: CalendarDay(unchecked: 2027, 9, 16)))

    // 표 범위 밖 매년 반복 D-day: 디데이 알림 없음, 연 단위 없음(매년), 100일 단위는 규칙대로 있음.
    let outOfTable = DDaySchedule(date: .lunar(LunarDate(year: .max, month: 1, day: 1)), repeatRule: .yearly)
    #expect(self.applicable(outOfTable) == [.hundredDays])
    // 없는 윤달, 반복 없음: 디데이 알림 없음, 연·100일 단위는 규칙대로 있음.
    let missingLeap = DDaySchedule(date: .lunar(LunarDate(year: 2026, month: 6, day: 1, isLeapMonth: true)))
    #expect(self.applicable(missingLeap) == [.anniversary, .hundredDays])

    // 적용 판정과 별개로 계획 결과는 빈 목록이다 (날짜를 구할 수 없다).
    let sources = [outOfTable, missingLeap].map { schedule in
      ReminderSource(
        dDayID: UUID(),
        schedule: schedule,
        time: .defaultReminderTime,
        dDayDaysBefore: [0, 2, 7, 30],
        anniversaryDaysBefore: [0, 2, 7, 30],
        hundredDayDaysBefore: [0, 2, 7, 30]
      )
    }
    #expect(NotificationPlanner.plan(sources, today: self.today, now: .defaultReminderTime, limit: .max).isEmpty)
  }
}
