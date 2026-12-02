import Core
import DDayStoreInterface
import Testing

struct ReminderSettingsTests {
  private let today = CalendarDay(year: 2026, month: 11, day: 26)!

  @Test("고를 수 있는 알림 날짜는 당일·2일 전·7일 전·30일 전 오름차순이다")
  func choicesAreFixed() {
    #expect(ReminderSettings.daysBeforeChoices == [0, 2, 7, 30])
  }

  @Test("범주 날짜도 선택지 밖 값(-1, 1, 14, 365)은 버린다")
  func dropsValuesOutsideChoices() {
    let category = ReminderCategorySettings(enabledDaysBefore: [-1, 0, 1, 14, 30, 365])
    #expect(category.enabledDaysBefore == [0, 30])
    #expect(category.isEnabled)
    let settings = Sample.reminder(days: [-1, 2, 365], anniversaryDays: [1, 7], hundredDayDays: [14])
    #expect(settings.dDay.enabledDaysBefore == [2])
    #expect(settings.anniversary.enabledDaysBefore == [7])
    #expect(settings.hundredDays.enabledDaysBefore.isEmpty)
  }

  @Test("범주 계획 날짜는 전체·범주가 켜져 있을 때만 켜진 날짜 오름차순")
  func categoryScheduledDays() {
    let settings = Sample.reminder(
      days: [30, 0, 7],
      dDay: true,
      anniversary: false,
      hundredDays: true,
      anniversaryDays: [2],
      hundredDayDays: [7, 2]
    )
    #expect(settings.scheduledDaysBefore(for: .dDay) == [0, 7, 30])
    #expect(settings.scheduledDaysBefore(for: .anniversary).isEmpty)
    #expect(settings.scheduledDaysBefore(for: .hundredDays) == [2, 7])
    #expect(settings[.anniversary].enabledDaysBefore == [2])
    let emptyDays = Sample.reminder(days: [], anniversary: true, hundredDays: true)
    for category in ReminderCategory.allCases {
      #expect(emptyDays.scheduledDaysBefore(for: category).isEmpty)
    }
  }

  @Test("전체를 끄면 모든 범주의 계획 날짜가 없고 범주 값은 남는다")
  func disabledKeepsCategoryValues() {
    let settings = Sample.reminder(isEnabled: false, days: [0, 2], anniversary: true, hundredDays: true)
    for category in ReminderCategory.allCases {
      #expect(settings.scheduledDaysBefore(for: category).isEmpty)
      #expect(settings[category].isEnabled)
      #expect(settings[category].enabledDaysBefore == [0, 2])
    }
  }

  @Test(
    "기본값: D-day 방식은 연·100일 단위 꺼짐, D+·1일째는 켜짐, 모두 당일·2일 전·7일 전, 오전 9시",
    arguments: CountingStyle.allCases
  )
  func defaults(style: CountingStyle) {
    let settings = ReminderSettings.defaults(for: style)
    #expect(settings.isEnabled)
    #expect(settings.time == Sample.time(9, 0))
    #expect(settings.dDay.isEnabled)
    #expect(settings.anniversary.isEnabled == (style != .dDay))
    #expect(settings.hundredDays.isEnabled == (style != .dDay))
    for category in ReminderCategory.allCases {
      #expect(settings[category].enabledDaysBefore == [0, 2, 7])
    }
    #expect(ReminderSettings.default == ReminderSettings.defaults(for: .dDay))
  }

  @Test("예약할 알림 여부는 적용되는 범주만 본다")
  func hasScheduledRemindersUsesApplicableCategories() {
    let passed = DDaySchedule(date: Sample.solar(2026, 11, 1))
    #expect(!Sample.reminder(dDay: true).hasScheduledReminders(for: passed, today: self.today))
    #expect(Sample.reminder(dDay: true, anniversary: true).hasScheduledReminders(for: passed, today: self.today))
    #expect(!Sample.reminder(isEnabled: false, anniversary: true).hasScheduledReminders(for: passed, today: self.today))
    #expect(!Sample.reminder(anniversary: true, anniversaryDays: []).hasScheduledReminders(
      for: passed,
      today: self.today
    ))

    let yearly = DDaySchedule(date: Sample.solar(2020, 12, 25), repeatRule: .yearly)
    #expect(!Sample.reminder(dDay: false, anniversary: true).hasScheduledReminders(for: yearly, today: self.today))
    #expect(Sample.reminder(dDay: true).hasScheduledReminders(for: yearly, today: self.today))
    #expect(Sample.reminder(dDay: false, hundredDays: true).hasScheduledReminders(for: yearly, today: self.today))
  }

  @Test("범주 값이 다르면 다른 설정이다")
  func categoriesAffectEquality() {
    #expect(Sample.reminder() == .default)
    #expect(Sample.reminder(anniversary: true) != .default)
    #expect(Sample.reminder(hundredDayDays: [30]) != .default)
    #expect(Sample.reminder(dDay: false) != .default)
  }
}
