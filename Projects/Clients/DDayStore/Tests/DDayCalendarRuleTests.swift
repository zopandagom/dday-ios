import Core
import DDayStoreInterface
import Foundation
import Testing

/// 달력(앱 달력·달력 위젯) 공용 규칙: 켜짐 규칙(전체·범주·적용)과 같은 날 순서.
struct DDayCalendarRuleTests {
  private let today = RuleSample.day(2026, 12, 2)

  private func days(_ dDay: DDay, _ year: Int, _ month: Int) -> [DDayCalendarDay] {
    let first = RuleSample.day(year, month, 1)
    let last = RuleSample.day(year, month, CalendarDay.numberOfDays(year: year, month: month))
    return DDayCalendarRule.days(of: dDay, in: first ... last, today: self.today)
  }

  @Test("전체 알림을 끄면 기념일은 없고 디데이 날짜는 보인다")
  func reminderOffHidesMilestones() {
    let dDay = RuleSample.dDay(
      1, RuleSample.day(2025, 12, 15), countingStyle: .dPlus, reminder: RuleSample.reminder(isEnabled: false)
    )
    #expect(self.days(dDay, 2026, 12).isEmpty)
    #expect(self.days(dDay, 2025, 12) == [DDayCalendarDay(mark: .start, day: RuleSample.day(2025, 12, 15))])
  }

  @Test("범주를 끄면 그 범주만 없다 (2024-03-25 시작 D+ → 2027-03: 3주년 3/25, D+1100 3/30)")
  func categoryOffHidesOnlyThatCategory() {
    let start = RuleSample.day(2024, 3, 25)
    let anniversary = DDayCalendarDay(mark: .milestone(.years(3)), day: RuleSample.day(2027, 3, 25))
    let hundred = DDayCalendarDay(mark: .milestone(.hundredDays(1100)), day: RuleSample.day(2027, 3, 30))
    let both = RuleSample.dDay(1, start, countingStyle: .dPlus, reminder: RuleSample.reminder())
    #expect(self.days(both, 2027, 3) == [anniversary, hundred])
    let noAnniversary = RuleSample.dDay(
      1, start, countingStyle: .dPlus, reminder: RuleSample.reminder(anniversary: false)
    )
    #expect(self.days(noAnniversary, 2027, 3) == [hundred])
    let noHundredDays = RuleSample.dDay(
      1, start, countingStyle: .dPlus, reminder: RuleSample.reminder(hundredDays: false)
    )
    #expect(self.days(noHundredDays, 2027, 3) == [anniversary])
  }

  @Test("범주가 켜져 있으면 범주 안 날짜 토글을 모두 꺼도 보인다")
  func categoryOnWithoutDaysStillShows() {
    let dDay = RuleSample.dDay(
      1, RuleSample.day(2024, 3, 25), countingStyle: .dPlus, reminder: RuleSample.reminder(days: [])
    )
    #expect(self.days(dDay, 2027, 3).count == 2)
  }

  @Test("적용되지 않는 범주는 켜져 있어도 없다 (매년 반복 D-day 는 N주년 없이 그해 날짜만, 1970-12-10 → 2026-12-10)")
  func notApplicableCategoryHidden() {
    // 매년 반복 D-day 에는 연 단위 범주가 적용되지 않는다 (Core `ReminderCategory.isApplicable`).
    let dDay = RuleSample.dDay(
      1, RuleSample.day(1970, 12, 10), repeatRule: .yearly, reminder: RuleSample.reminder()
    )
    let result = self.days(dDay, 2026, 12)
    #expect(result.contains(DDayCalendarDay(mark: .target, day: RuleSample.day(2026, 12, 10))))
    #expect(!result.contains { $0.mark == .milestone(.years(56)) })
    #expect(result.allSatisfy { day in
      if case .milestone(.years) = day.mark {
        return false
      }
      return true
    })
  }

  @Test("같은 날은 종류(디데이 날짜 → N주년 → 100일 단위) → 만든 시각 → id 순서")
  func orderingWithinDay() {
    let day = RuleSample.day(2026, 12, 2)
    let hundred = (
      dDay: RuleSample.dDay(1, RuleSample.day(2026, 8, 25)),
      mark: DDayCalendarMark.milestone(.hundredDays(100))
    )
    let anniversary = (
      dDay: RuleSample.dDay(2, RuleSample.day(2025, 12, 2)),
      mark: DDayCalendarMark.milestone(.years(1))
    )
    let laterTarget = (dDay: RuleSample.dDay(3, day, createdAt: 500), mark: DDayCalendarMark.target)
    let earlierStart = (dDay: RuleSample.dDay(4, day, createdAt: 100), mark: DDayCalendarMark.start)
    let sameTimeB = (dDay: RuleSample.dDay(6, day, createdAt: 300), mark: DDayCalendarMark.target)
    let sameTimeA = (dDay: RuleSample.dDay(5, day, createdAt: 300), mark: DDayCalendarMark.target)
    let sorted = [hundred, anniversary, laterTarget, sameTimeB, earlierStart, sameTimeA]
      .sorted(by: DDayCalendarRule.isOrderedBefore)
    #expect(sorted.map(\.dDay.id) == [
      earlierStart.dDay.id, sameTimeA.dDay.id, sameTimeB.dDay.id, laterTarget.dDay.id,
      anniversary.dDay.id, hundred.dDay.id,
    ])
  }

  @Test("목표일과 시작일은 같은 순위라 만든 시각으로 정한다")
  func targetAndStartShareRank() {
    let day = RuleSample.day(2026, 12, 2)
    let start = (dDay: RuleSample.dDay(1, day, createdAt: 100), mark: DDayCalendarMark.start)
    let target = (dDay: RuleSample.dDay(2, day, createdAt: 200), mark: DDayCalendarMark.target)
    #expect(DDayCalendarRule.isOrderedBefore(start, target))
    #expect(!DDayCalendarRule.isOrderedBefore(target, start))
    #expect(!DDayCalendarRule.isOrderedBefore(start, start))
  }
}

/// 테스트 값 만들기. 테스트라 강제 언래핑을 쓴다.
private enum RuleSample {
  static func day(_ year: Int, _ month: Int, _ day: Int) -> CalendarDay {
    CalendarDay(year: year, month: month, day: day)!
  }

  static func id(_ number: Int) -> UUID {
    UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", number))!
  }

  /// id 가 `number`, 생성 시각이 `createdAt`(초, 없으면 number × 10)인 양력 디데이.
  static func dDay(
    _ number: Int,
    _ day: CalendarDay,
    repeatRule: RepeatRule = .none,
    countingStyle: CountingStyle = .dDay,
    reminder: ReminderSettings? = nil,
    createdAt: TimeInterval? = nil
  ) -> DDay {
    let created = Date(timeIntervalSince1970: createdAt ?? TimeInterval(number * 10))
    return DDay(
      id: self.id(number),
      title: "디데이 \(number)",
      schedule: DDaySchedule(date: .solar(day), repeatRule: repeatRule, countingStyle: countingStyle),
      reminder: reminder ?? .defaults(for: countingStyle),
      createdAt: created,
      updatedAt: created
    )
  }

  /// 전체·범주 켜짐을 정한 알림 설정. 날짜 토글은 `days`.
  static func reminder(
    isEnabled: Bool = true,
    anniversary: Bool = true,
    hundredDays: Bool = true,
    days: Set<Int> = [0, 2, 7]
  ) -> ReminderSettings {
    ReminderSettings(
      isEnabled: isEnabled,
      time: .defaultReminderTime,
      dDay: ReminderCategorySettings(enabledDaysBefore: days),
      anniversary: ReminderCategorySettings(isEnabled: anniversary, enabledDaysBefore: days),
      hundredDays: ReminderCategorySettings(isEnabled: hundredDays, enabledDaysBefore: days)
    )
  }
}
