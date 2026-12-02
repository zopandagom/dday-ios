import Core

/// 보이는 달 칸의 음력 (순수 함수, 한국천문연구원 기준 Core 표).
enum CalendarLunar {
  /// 그 달 날짜마다 음력. 변환 범위(`KoreanLunarCalendar.supportedSolarRange`) 밖 날짜는 키가 없다.
  static func days(in month: CalendarMonth) -> [CalendarDay: LunarDate] {
    var result: [CalendarDay: LunarDate] = [:]
    for day in month.days {
      if let lunar = KoreanLunarCalendar.lunarDate(from: day) {
        result[day] = lunar
      }
    }
    return result
  }
}
