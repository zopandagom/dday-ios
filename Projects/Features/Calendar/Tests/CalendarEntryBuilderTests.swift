import Core
import DDayStoreInterface
import Foundation
import Testing
@testable import CalendarFeature

struct CalendarEntryBuilderTests {
  private let today = CalendarSample.day(2026, 12, 2)

  private func entries(
    _ dDays: [DDay],
    _ year: Int,
    _ month: Int,
    folders: [DDayFolder] = []
  ) -> [CalendarDay: [CalendarEntry]] {
    CalendarEntryBuilder.entries(
      dDays: dDays,
      folders: folders,
      month: CalendarSample.month(year, month),
      today: self.today
    )
  }

  /// 날짜별 종류만.
  private func kinds(_ entries: [CalendarDay: [CalendarEntry]]) -> [CalendarDay: [CalendarEntryKind]] {
    entries.mapValues { $0.map(\.kind) }
  }

  @Test("전체 알림을 끄면 기념일은 없고 디데이 날짜는 보인다")
  func reminderOffHidesMilestones() {
    let dDay = CalendarSample.dDay(
      1,
      CalendarSample.day(2025, 12, 15),
      countingStyle: .dPlus,
      reminder: CalendarSample.reminder(isEnabled: false)
    )
    #expect(self.entries([dDay], 2026, 12).isEmpty)
    #expect(self.kinds(self.entries([dDay], 2025, 12)) == [CalendarSample.day(2025, 12, 15): [.start]])
  }

  @Test("범주를 끄면 그 범주만 없다 (2024-03-25 시작 D+ → 2027-03: 3주년 3/25, D+1100 3/30)")
  func categoryOffHidesOnlyThatCategory() {
    let start = CalendarSample.day(2024, 3, 25)
    let both = CalendarSample.dDay(1, start, countingStyle: .dPlus, reminder: CalendarSample.reminder())
    #expect(self.kinds(self.entries([both], 2027, 3)) == [
      CalendarSample.day(2027, 3, 25): [.anniversary(years: 3)],
      CalendarSample.day(2027, 3, 30): [.daysSince(1100)],
    ])
    let noAnniversary = CalendarSample.dDay(
      1, start, countingStyle: .dPlus, reminder: CalendarSample.reminder(anniversary: false)
    )
    #expect(self.kinds(self.entries([noAnniversary], 2027, 3)) == [CalendarSample.day(2027, 3, 30): [.daysSince(1100)]])
    let noHundredDays = CalendarSample.dDay(
      1, start, countingStyle: .dPlus, reminder: CalendarSample.reminder(hundredDays: false)
    )
    #expect(self.kinds(self.entries([noHundredDays], 2027, 3)) == [
      CalendarSample.day(2027, 3, 25): [.anniversary(years: 3)],
    ])
  }

  @Test("범주가 켜져 있으면 범주 안 날짜 토글을 모두 꺼도 보인다")
  func categoryOnWithoutDaysStillShows() {
    let dDay = CalendarSample.dDay(
      1,
      CalendarSample.day(2024, 3, 25),
      countingStyle: .dPlus,
      reminder: CalendarSample.reminder(days: [])
    )
    #expect(self.entries([dDay], 2027, 3).count == 2)
  }

  @Test("폴더는 지금 목록에서 찾고, 목록에 없거나 미분류면 nil")
  func folderLookup() {
    let folder = CalendarSample.folders[2]
    let day = CalendarSample.day(2026, 12, 25)
    let filed = CalendarSample.dDay(1, day, folderID: folder.id)
    let missing = CalendarSample.dDay(2, day, folderID: CalendarSample.id(999))
    let unfiled = CalendarSample.dDay(3, day)
    let result = self.entries([filed, missing, unfiled], 2026, 12, folders: CalendarSample.folders)[day] ?? []
    #expect(result.map(\.folder) == [folder, nil, nil])
  }

  @Test("100일 단위: 1일째 방식은 .dayCount, D+ 방식은 .daysSince")
  func hundredDaysKind() {
    let dayOne = CalendarSample.dDay(1, CalendarSample.day(2026, 8, 25), countingStyle: .dayOne)
    let dPlus = CalendarSample.dDay(2, CalendarSample.day(2024, 3, 25), countingStyle: .dPlus)
    let result = self.kinds(self.entries([dayOne, dPlus], 2026, 12))
    #expect(result[CalendarSample.day(2026, 12, 2)] == [.dayCount(100)])
    #expect(result[CalendarSample.day(2026, 12, 20)] == [.daysSince(1000)])
  }

  @Test("D-day 당일 포함이면 100일 단위는 날짜 + 99 에 .daysSince (2026-08-25 → 12/2 D+100)")
  func hundredDaysOfDDayIncludingStartDay() {
    let base = CalendarSample.dDay(1, CalendarSample.day(2026, 8, 25), reminder: CalendarSample.reminder())
    let dDay = DDay(
      id: base.id,
      title: base.title,
      schedule: DDaySchedule(date: base.schedule.date, includesStartDay: true),
      reminder: base.reminder,
      createdAt: base.createdAt,
      updatedAt: base.updatedAt
    )
    #expect(self.kinds(self.entries([dDay], 2026, 12)) == [CalendarSample.day(2026, 12, 2): [.daysSince(100)]])
  }

  @Test("D-day 목표일은 .target, 매년 반복 D-day 는 그해 날짜")
  func targetKind() {
    let once = CalendarSample.dDay(1, CalendarSample.day(2026, 12, 25))
    let yearly = CalendarSample.dDay(2, CalendarSample.day(1970, 12, 10), repeatRule: .yearly)
    #expect(self.kinds(self.entries([once, yearly], 2026, 12)) == [
      CalendarSample.day(2026, 12, 10): [.target],
      CalendarSample.day(2026, 12, 25): [.target],
    ])
  }

  @Test("같은 날은 종류(디데이 날짜 → N주년 → 100일 단위) → 만든 시각 → id 순서")
  func sortingWithinDay() {
    let day = CalendarSample.day(2026, 12, 2)
    let hundred = CalendarSample.dDay(1, CalendarSample.day(2026, 8, 25), countingStyle: .dayOne)
    let anniversary = CalendarSample.dDay(2, CalendarSample.day(2025, 12, 2), countingStyle: .dPlus)
    let laterTarget = CalendarSample.dDay(3, day, createdAt: Date(timeIntervalSince1970: 500))
    let earlierTarget = CalendarSample.dDay(4, day, createdAt: Date(timeIntervalSince1970: 100))
    let sameTimeB = CalendarSample.dDay(6, day, createdAt: Date(timeIntervalSince1970: 300))
    let sameTimeA = CalendarSample.dDay(5, day, createdAt: Date(timeIntervalSince1970: 300))
    let result = self.entries([hundred, anniversary, laterTarget, sameTimeB, earlierTarget, sameTimeA], 2026, 12)[day]
    #expect(result?.map(\.dDay.id) == [
      earlierTarget.id, sameTimeA.id, sameTimeB.id, laterTarget.id, anniversary.id, hundred.id,
    ])
    #expect(result?.map(\.kind) == [.target, .target, .target, .target, .anniversary(years: 1), .dayCount(100)])
  }

  @Test("다른 디데이끼리는 같은 날이어도 둘 다 보이고, 키는 모두 그 달 안이다")
  func differentDDaysSameDayAndKeysInMonth() {
    let day = CalendarSample.day(2026, 12, 25)
    let first = CalendarSample.dDay(1, day)
    let second = CalendarSample.dDay(2, day, countingStyle: .dPlus)
    let longRunning = CalendarSample.dDay(3, CalendarSample.day(2000, 1, 1), countingStyle: .dPlus)
    let result = self.entries([first, second, longRunning], 2026, 12)
    #expect(result[day]?.count == 2)
    let month = CalendarSample.month(2026, 12)
    #expect(result.keys.allSatisfy { month.contains($0) })
    #expect(result.values.allSatisfy { !$0.isEmpty })
  }
}
