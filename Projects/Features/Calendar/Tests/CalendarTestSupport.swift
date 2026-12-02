import Core
import DDayStoreInterface
import DDayStoreTesting
import Foundation
@testable import CalendarFeature

/// 테스트 값 만들기. 테스트라 강제 언래핑을 쓴다.
enum CalendarSample {
  static func day(_ year: Int, _ month: Int, _ day: Int) -> CalendarDay {
    CalendarDay(year: year, month: month, day: day)!
  }

  static func month(_ year: Int, _ month: Int) -> CalendarMonth {
    CalendarMonth(year: year, month: month)!
  }

  static func id(_ number: Int) -> UUID {
    UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", number))!
  }

  /// id 와 생성 시각이 `number` 로 정해지는 디데이 (번호가 작을수록 먼저 만든 것). 알림은 세는 방식 기본값.
  static func dDay(
    _ number: Int,
    _ day: CalendarDay,
    repeatRule: RepeatRule = .none,
    countingStyle: CountingStyle = .dDay,
    reminder: ReminderSettings? = nil,
    folderID: UUID? = nil,
    createdAt: Date? = nil
  ) -> DDay {
    let created = createdAt ?? Date(timeIntervalSince1970: TimeInterval(number * 10))
    return DDay(
      id: self.id(number),
      title: "디데이 \(number)",
      schedule: DDaySchedule(date: .solar(day), repeatRule: repeatRule, countingStyle: countingStyle),
      reminder: reminder ?? .defaults(for: countingStyle),
      createdAt: created,
      updatedAt: created,
      folderID: folderID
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

  /// Fake 기본 폴더 (생일·가족·연인·친구·기타 순서).
  static let folders = DDayStoreClientFake.defaultFolders
}
