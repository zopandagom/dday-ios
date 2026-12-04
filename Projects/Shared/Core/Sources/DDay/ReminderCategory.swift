/// 알림 범주. 날짜 전·후 기준: 디데이 날짜 전에는 디데이 알림, 지난 뒤에는 그 날짜부터 센 N주년·100일 단위.
/// 순서(allCases)가 편집 화면 표시 순서다.
public enum ReminderCategory: Hashable, Sendable, CaseIterable {
  /// D-day 방식은 목표일(매년이면 다음 날짜들), D+·1일째 방식은 시작일.
  case dDay
  /// N주년 (디데이 날짜와 같은 날짜, 세는 방식과 무관).
  case anniversary
  /// 100일 단위 (D-day·D+ 는 날짜+100k일 "D+100", 당일 포함 D-day 는 +100k−1일 "D+100", 1일째는 +100k−1일 "100일째").
  case hundredDays
}

public extension ReminderCategory {
  /// 이 디데이에 이 범주가 있는지 (편집 화면 노출 = 예약 대상). 계획기·편집 화면·권한 요청이 같은 규칙을 쓴다.
  /// - 매년 반복 = D-day 방식이고 반복이 매년 (D+·1일째의 반복 값은 보지 않는다, `DDayCalculator.dayCount` 와 같다).
  /// - dDay: 처음 날짜(양력 변환, `originalDay`)를 구할 수 없으면 없음 (매년 반복이어도, 이 판단이 먼저).
  ///   구할 수 있으면 매년 반복이면 늘, 아니면 처음 날짜가 `today` 이후(오늘 포함)일 때.
  /// - anniversary: 매년 반복이 아니면.
  /// - hundredDays: 늘.
  func isApplicable(to schedule: DDaySchedule, today: CalendarDay) -> Bool {
    let repeatsYearly = schedule.countingStyle == .dDay && schedule.repeatRule == .yearly
    switch self {
    case .dDay:
      guard let original = DDayCalculator.originalDay(of: schedule.date) else { return false }
      return repeatsYearly || original >= today
    case .anniversary:
      return !repeatsYearly
    case .hundredDays:
      return true
    }
  }
}
