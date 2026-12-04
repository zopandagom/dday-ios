import AppPreferencesInterface
import AppPreferencesTesting
import Core
import Testing
@testable import WidgetFeature

struct CalendarWidgetPagingTests {
  let today = WidgetSample.day(2026, 12, 4)
  let thisMonth = WidgetSample.month(2026, 12)

  func record(_ year: Int, _ month: Int, turnedOn: CalendarDay? = nil) -> CalendarWidgetMonthRecord {
    CalendarWidgetMonthRecord(month: WidgetSample.month(year, month), turnedOn: turnedOn ?? self.today)
  }

  // MARK: - displayedMonth

  @Test("기록 없음 → 오늘의 달, 오늘 넘긴 기록 → 기록의 달")
  func displayedMonth() {
    #expect(CalendarWidgetPaging.displayedMonth(record: nil, today: self.today) == self.thisMonth)
    #expect(CalendarWidgetPaging.displayedMonth(record: self.record(2027, 2), today: self.today)
      == WidgetSample.month(2027, 2))
  }

  @Test("어제 넘긴 기록·내일 날짜 기록(시간대 이동) → 오늘의 달")
  func staleRecord() {
    let yesterday = self.record(2027, 2, turnedOn: WidgetSample.day(2026, 12, 3))
    let tomorrow = self.record(2027, 2, turnedOn: WidgetSample.day(2026, 12, 5))
    #expect(CalendarWidgetPaging.displayedMonth(record: yesterday, today: self.today) == self.thisMonth)
    #expect(CalendarWidgetPaging.displayedMonth(record: tomorrow, today: self.today) == self.thisMonth)
  }

  // MARK: - record(after:)

  @Test("이번 달에서 next → (다음 달, 오늘), previous → (지난달, 오늘)")
  func turnFromThisMonth() {
    #expect(CalendarWidgetPaging.record(after: .next, from: nil, today: self.today) == self.record(2027, 1))
    #expect(CalendarWidgetPaging.record(after: .previous, from: nil, today: self.today) == self.record(2026, 11))
  }

  @Test("12월에서 next → 다음 해 1월, 넘긴 달(+1)에서 previous → 이번 달(nil)")
  func yearBoundaryAndBack() {
    let december = self.record(2027, 12)
    #expect(CalendarWidgetPaging.record(after: .next, from: december, today: self.today) == self.record(2028, 1))
    #expect(CalendarWidgetPaging.record(after: .previous, from: self.record(2027, 1), today: self.today) == nil)
  }

  @Test("thisMonth → nil")
  func thisMonthClears() {
    #expect(CalendarWidgetPaging.record(after: .thisMonth, from: self.record(2027, 5), today: self.today) == nil)
    #expect(CalendarWidgetPaging.record(after: .thisMonth, from: nil, today: self.today) == nil)
  }

  @Test("어제 기록(+3달)에서 next → 이번 달 +1 (기록 +4 아님)")
  func staleRecordTurnsFromThisMonth() {
    let stale = self.record(2027, 3, turnedOn: WidgetSample.day(2026, 12, 3))
    #expect(CalendarWidgetPaging.record(after: .next, from: stale, today: self.today) == self.record(2027, 1))
  }

  @Test("범위 끝: 9999-12 에서 next → (9999-12, 오늘), 0001-01 에서 previous → (0001-01, 오늘)")
  func rangeLimits() {
    #expect(CalendarWidgetPaging.record(after: .next, from: self.record(9999, 12), today: self.today)
      == self.record(9999, 12))
    #expect(CalendarWidgetPaging.record(after: .previous, from: self.record(1, 1), today: self.today)
      == self.record(1, 1))
  }

  // MARK: - canTurn

  @Test("canTurn: 9999-12 next 없음·previous 있음, 0001-01 previous 없음, thisMonth 는 이번 달이 아닐 때만")
  func canTurn() {
    let last = WidgetSample.month(9999, 12)
    let first = WidgetSample.month(1, 1)
    #expect(!CalendarWidgetPaging.canTurn(.next, from: last, today: self.today))
    #expect(CalendarWidgetPaging.canTurn(.previous, from: last, today: self.today))
    #expect(!CalendarWidgetPaging.canTurn(.previous, from: first, today: self.today))
    #expect(CalendarWidgetPaging.canTurn(.next, from: first, today: self.today))
    #expect(!CalendarWidgetPaging.canTurn(.thisMonth, from: self.thisMonth, today: self.today))
    #expect(CalendarWidgetPaging.canTurn(.thisMonth, from: WidgetSample.month(2027, 1), today: self.today))
  }

  // MARK: - apply

  @Test("apply: 기록 없음에서 next 두 번 → 쓰기 [(+1), (+2)], 반환 +2 달")
  func applyNextTwice() {
    let fake = AppPreferencesClientFake()
    CalendarWidgetPaging.apply(.next, store: fake, today: self.today)
    let month = CalendarWidgetPaging.apply(.next, store: fake, today: self.today)
    #expect(fake.calendarWidgetMonthWrites == [self.record(2027, 1), self.record(2027, 2)])
    #expect(month == WidgetSample.month(2027, 2))
  }

  @Test("apply: 넘긴 달에서 thisMonth → 마지막 쓰기 nil, 반환 이번 달")
  func applyThisMonth() {
    let fake = AppPreferencesClientFake(calendarWidgetMonth: self.record(2027, 3))
    let month = CalendarWidgetPaging.apply(.thisMonth, store: fake, today: self.today)
    #expect(fake.calendarWidgetMonthWrites == [nil])
    #expect(fake.calendarWidgetMonth() == nil)
    #expect(month == self.thisMonth)
  }
}
