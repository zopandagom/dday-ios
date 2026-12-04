import AppPreferencesInterface
import Core

/// 달력 위젯 머리줄 버튼.
public enum CalendarWidgetTurn: String, CaseIterable, Hashable, Sendable {
  /// ◀ 이전 달.
  case previous
  /// ▶ 다음 달.
  case next
  /// 제목 (이번 달이 아닐 때만 버튼): 이번 달로.
  case thisMonth
}

/// 달력 위젯이 볼 달의 규칙 (순수). 범위는 앱 달력과 같은 `CalendarMonth.adding(months:)`(1년 1월 ~ 9999년 12월).
/// 기록은 위젯 확장 자기 저장 공간에 하나라 모든 달력 위젯이 함께 넘어간다 (폴더가 달라도).
public enum CalendarWidgetPaging {
  /// 보는 달: 기록이 없거나 `turnedOn != today`(자정 지남·시간대·시계 변경)면 `CalendarMonth(containing: today)`,
  /// 같으면 기록의 달.
  public static func displayedMonth(record: CalendarWidgetMonthRecord?, today: CalendarDay) -> CalendarMonth {
    guard let record, record.turnedOn == today else { return CalendarMonth(containing: today) }
    return record.month
  }

  /// 그 버튼을 보일지: previous/next 는 `month.adding(∓1) != nil`, thisMonth 는 `month` 가 이번 달이 아닐 때.
  public static func canTurn(_ turn: CalendarWidgetTurn, from month: CalendarMonth, today: CalendarDay) -> Bool {
    switch turn {
    case .previous: month.adding(months: -1) != nil
    case .next: month.adding(months: 1) != nil
    case .thisMonth: month != CalendarMonth(containing: today)
    }
  }

  /// 버튼 뒤 남길 기록 (nil = 지움). 기준은 기록의 달이 아니라 `displayedMonth(record:today:)`(낡은 기록이면 이번 달).
  /// previous/next: 기준 ±1 달. 결과가 이번 달이면 nil, 아니면 (그 달, today). 범위 밖이면 기준을 그대로
  /// (이번 달이면 nil, 아니면 (기준, today)). thisMonth: nil.
  public static func record(
    after turn: CalendarWidgetTurn,
    from record: CalendarWidgetMonthRecord?,
    today: CalendarDay
  ) -> CalendarWidgetMonthRecord? {
    let base = self.displayedMonth(record: record, today: today)
    let target: CalendarMonth = switch turn {
    case .previous: base.adding(months: -1) ?? base
    case .next: base.adding(months: 1) ?? base
    case .thisMonth: CalendarMonth(containing: today)
    }
    guard target != CalendarMonth(containing: today) else { return nil }
    return CalendarWidgetMonthRecord(month: target, turnedOn: today)
  }

  /// 버튼 처리 한 번: 읽기 → `record(after:)` → 쓰기를 await 없이 동기로 (확장 intent 가 MainActor 에서 부르므로
  /// 연속 탭도 하나씩 앞 결과 위에 쌓인다). 늘 쓴다(같은 값이어도). 돌려주는 값은 새로 보는 달.
  @discardableResult
  public static func apply(
    _ turn: CalendarWidgetTurn,
    store: any CalendarWidgetMonthStore,
    today: CalendarDay
  ) -> CalendarMonth {
    let next = self.record(after: turn, from: store.calendarWidgetMonth(), today: today)
    store.setCalendarWidgetMonth(next)
    return self.displayedMonth(record: next, today: today)
  }
}
