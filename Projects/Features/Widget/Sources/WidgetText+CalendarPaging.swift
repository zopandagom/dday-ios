import Core
import Foundation

/// 달력 위젯 머리줄 버튼 문구 (`WidgetText` 와 같은 카탈로그·규칙).
extension WidgetText {
  /// ◀ 의 VoiceOver 라벨 ("이전 달", "Previous Month").
  static var previousMonth: LocalizedStringResource { self.resource("widget.calendar.previousMonth") }
  /// ▶ 의 VoiceOver 라벨 ("다음 달", "Next Month").
  static var nextMonth: LocalizedStringResource { self.resource("widget.calendar.nextMonth") }

  /// 이번 달이 아닌 달 제목 버튼의 VoiceOver 라벨 ("2027년 1월, 이번 달로", "January 2027, Back to This Month").
  static func backToThisMonthLabel(_ month: CalendarMonth, locale: Locale) -> String {
    self.localized(
      self.resource("widget.calendar.backToThisMonth \(self.monthTitle(month, locale: locale))"),
      locale: locale
    )
  }
}
