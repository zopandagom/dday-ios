import Core
import Foundation

/// 달력(앱 달력·달력 위젯)에 디데이를 보일 규칙. 두 화면이 같은 날짜·같은 순서를 보이도록 여기 한 곳에 둔다.
public enum DDayCalendarRule {
  /// `range`(양 끝 포함) 안에서 이 디데이를 달력에 보일 날짜 (`DDayCalculator.calendarDays` 결과 그대로, 날짜 오름차순).
  /// - N주년: 알림 전체(`reminder.isEnabled`)와 그 범주 스위치(`reminder.anniversary.isEnabled`)가 켜졌을 때.
  /// - 100일 단위: 알림 전체와 `reminder.hundredDays.isEnabled` 가 켜졌을 때.
  /// - 범주 안 날짜 토글은 보지 않는다. 적용 여부(`ReminderCategory.isApplicable`)는 Core 가 `today` 로 본다.
  public static func days(
    of dDay: DDay,
    in range: ClosedRange<CalendarDay>,
    today: CalendarDay
  ) -> [DDayCalendarDay] {
    let reminder = dDay.reminder
    return DDayCalculator.calendarDays(
      of: dDay.schedule,
      in: range,
      showsAnniversaries: reminder.isEnabled && reminder.anniversary.isEnabled,
      showsHundredDays: reminder.isEnabled && reminder.hundredDays.isEnabled,
      today: today
    )
  }

  /// 같은 날 순서: 종류 순위(디데이 날짜 → N주년 → 100일 단위) → `dDay.createdAt` → `dDay.id.uuidString`
  /// (홈의 fetchAll 순서와 같은 동점 처리, 로캘 무관).
  public static func isOrderedBefore(
    _ lhs: (dDay: DDay, mark: DDayCalendarMark),
    _ rhs: (dDay: DDay, mark: DDayCalendarMark)
  ) -> Bool {
    let lhsRank = self.rank(of: lhs.mark)
    let rhsRank = self.rank(of: rhs.mark)
    if lhsRank != rhsRank {
      return lhsRank < rhsRank
    }
    if lhs.dDay.createdAt != rhs.dDay.createdAt {
      return lhs.dDay.createdAt < rhs.dDay.createdAt
    }
    return lhs.dDay.id.uuidString < rhs.dDay.id.uuidString
  }

  /// 같은 날 정렬 순위: 디데이 날짜(목표일·시작일) 0 → N주년 1 → 100일 단위 2.
  private static func rank(of mark: DDayCalendarMark) -> Int {
    switch mark {
    case .target, .start: 0
    case .milestone(.years): 1
    case .milestone(.hundredDays): 2
    }
  }
}
