import Core
import DDayStoreInterface
import DDayStoreTesting
import Foundation
import Testing
@testable import DDayEditorFeature

/// 알림 범주 (디데이 알림·연 단위·100일 단위): 기본값, 세는 방식 기본값 따라가기, 노출(`visibleReminderCategories`),
/// 숨은 범주 값 보존, 범주 스위치·날짜 이벤트. 오늘은 `EditorSample.today`(2026-11-26).
@MainActor
struct DDayEditorModelReminderCategoryTests {
  /// 노출 판단 경우: 날짜·반복·세는 방식과 보여야 할 범주.
  struct VisibilityCase: Sendable, CustomTestStringConvertible {
    let name: String
    let date: CalendarDay
    let repeatRule: RepeatRule
    let countingStyle: CountingStyle
    let expected: [ReminderCategory]

    var testDescription: String { self.name }
  }

  nonisolated static let pastDay = EditorSample.day(2025, 5, 1)
  nonisolated static let futureDay = EditorSample.day(2027, 3, 14)

  nonisolated static let visibilityCases: [VisibilityCase] = [
    VisibilityCase(
      name: "지난 반복 없음 D-day",
      date: Self.pastDay,
      repeatRule: .none,
      countingStyle: .dDay,
      expected: [.anniversary, .hundredDays]
    ),
    VisibilityCase(
      name: "오늘인 반복 없음 D-day",
      date: EditorSample.today,
      repeatRule: .none,
      countingStyle: .dDay,
      expected: [.dDay, .anniversary, .hundredDays]
    ),
    VisibilityCase(
      name: "미래 반복 없음 D-day",
      date: Self.futureDay,
      repeatRule: .none,
      countingStyle: .dDay,
      expected: [.dDay, .anniversary, .hundredDays]
    ),
    VisibilityCase(
      name: "지난 매년 D-day",
      date: Self.pastDay,
      repeatRule: .yearly,
      countingStyle: .dDay,
      expected: [.dDay, .hundredDays]
    ),
    VisibilityCase(
      name: "미래 매년 D-day",
      date: Self.futureDay,
      repeatRule: .yearly,
      countingStyle: .dDay,
      expected: [.dDay, .hundredDays]
    ),
    VisibilityCase(
      name: "지난 D+ (저장된 매년 반복은 보지 않는다)",
      date: Self.pastDay,
      repeatRule: .yearly,
      countingStyle: .dPlus,
      expected: [.anniversary, .hundredDays]
    ),
    VisibilityCase(
      name: "미래 1일째",
      date: Self.futureDay,
      repeatRule: .none,
      countingStyle: .dayOne,
      expected: [.dDay, .anniversary, .hundredDays]
    ),
  ]

  /// 저장값에서 범주 하나의 값.
  func settings(_ category: ReminderCategory, in reminder: ReminderSettings) -> ReminderCategorySettings {
    switch category {
    case .dDay: reminder.dDay
    case .anniversary: reminder.anniversary
    case .hundredDays: reminder.hundredDays
    }
  }

  /// 세 범주가 모두 켜진(날짜 당일·30일 전) 저장된 디데이.
  func allCategoriesDDay(
    date: CalendarDay = Self.futureDay,
    repeatRule: RepeatRule = .none,
    countingStyle: CountingStyle = .dDay
  ) -> DDay {
    EditorSample.dDay(
      date: .solar(date),
      repeatRule: repeatRule,
      countingStyle: countingStyle,
      reminder: EditorSample.reminder([0, 30], anniversary: true, hundredDays: true)
    )
  }

  // MARK: 기본값

  @Test("추가 모드 기본: 세 범주 당일·2일 전·7일 전, D-day 방식이라 연·100일 단위 꺼짐")
  func addModeDefaults() {
    let model = makeEditor(.add)

    #expect(model.dDayReminder == ReminderCategorySettings(isEnabled: true, enabledDaysBefore: [0, 2, 7]))
    #expect(model.anniversaryReminder == ReminderCategorySettings(isEnabled: false, enabledDaysBefore: [0, 2, 7]))
    #expect(model.hundredDayReminder == ReminderCategorySettings(isEnabled: false, enabledDaysBefore: [0, 2, 7]))
    #expect(model.draft.reminder == ReminderSettings.defaults(for: .dDay))
    // 오늘 날짜·반복 없음이라 세 범주가 모두 보인다.
    #expect(model.visibleReminderCategories == [.dDay, .anniversary, .hundredDays])
  }

  @Test("추가 모드에서 스위치를 안 건드렸으면 세는 방식을 따라 연·100일 단위 켜짐이 바뀌고, 되돌리면 변경 없음")
  func addModeFollowsCountingStyleDefaults() {
    let model = makeEditor(.add)
    // 날짜 이벤트는 따라가기를 멈추지 않고, 세는 방식이 바뀌어도 날짜는 그대로다.
    model.reminderDayEnabledChanged(category: .hundredDays, daysBefore: 30, isEnabled: true)

    for style in [CountingStyle.dPlus, .dayOne] {
      model.countingStyleChanged(style)

      #expect(model.anniversaryReminder == ReminderCategorySettings(isEnabled: true, enabledDaysBefore: [0, 2, 7]))
      #expect(model.hundredDayReminder == ReminderCategorySettings(isEnabled: true, enabledDaysBefore: [0, 2, 7, 30]))
      #expect(model.dDayReminder == ReminderCategorySettings(isEnabled: true, enabledDaysBefore: [0, 2, 7]))
    }

    // .dayOne 이 당일 포함을 켰으니 끄고 돌아가야 처음 값과 같다.
    model.includesStartDayChanged(false)
    model.countingStyleChanged(.dDay)
    #expect(!model.anniversaryReminder.isEnabled)
    #expect(!model.hundredDayReminder.isEnabled)
    #expect(model.hundredDayReminder.enabledDaysBefore == [0, 2, 7, 30])

    model.reminderDayEnabledChanged(category: .hundredDays, daysBefore: 30, isEnabled: false)
    #expect(!model.hasChanges)
  }

  @Test(
    "추가 모드에서 연·100일 단위 스위치를 바꾼 뒤에는 세는 방식을 바꿔도 그대로",
    arguments: [ReminderCategory.anniversary, .hundredDays]
  )
  func addModeStopsFollowingAfterCategorySwitch(category: ReminderCategory) {
    let model = makeEditor(.add)

    model.reminderCategoryEnabledChanged(category, isEnabled: true)
    let reminder = model.draft.reminder
    #expect(self.settings(category, in: reminder).isEnabled)

    model.countingStyleChanged(.dPlus)
    #expect(model.draft.reminder == reminder)
    model.countingStyleChanged(.dayOne)
    #expect(model.draft.reminder == reminder)
    model.countingStyleChanged(.dDay)
    #expect(model.draft.reminder == reminder)
  }

  @Test("추가 모드에서 디데이 알림 스위치는 세는 방식 기본값 따라가기를 멈추지 않는다")
  func addModeDDaySwitchKeepsFollowing() {
    let model = makeEditor(.add)

    model.reminderCategoryEnabledChanged(.dDay, isEnabled: false)
    model.countingStyleChanged(.dPlus)

    #expect(!model.dDayReminder.isEnabled)
    #expect(model.anniversaryReminder.isEnabled)
    #expect(model.hundredDayReminder.isEnabled)
  }

  @Test("수정 모드는 세는 방식을 바꿔도 범주 값이 그대로", arguments: CountingStyle.allCases)
  func editModeKeepsCategoriesOnCountingStyleChange(style: CountingStyle) {
    let dDay = EditorSample.dDay(
      date: .solar(Self.futureDay),
      repeatRule: .none,
      countingStyle: .dPlus,
      reminder: EditorSample.reminder([0, 30], anniversary: false, hundredDays: true)
    )
    let (model, _) = makeEditEditor(dDay)

    model.countingStyleChanged(style)

    #expect(model.draft.reminder == dDay.reminder)
    #expect(!model.anniversaryReminder.isEnabled)
    #expect(model.hundredDayReminder.isEnabled)
  }

  // MARK: 노출

  @Test(
    "보이는 범주: 지난 반복 없음은 연·100일 단위, 미래는 셋, 매년 D-day 는 디데이·100일 단위",
    arguments: Self.visibilityCases
  )
  func visibleCategories(testCase: VisibilityCase) {
    let (model, _) = makeEditEditor(self.allCategoriesDDay(
      date: testCase.date,
      repeatRule: testCase.repeatRule,
      countingStyle: testCase.countingStyle
    ))

    #expect(model.visibleReminderCategories == testCase.expected)
  }

  @Test("날짜·반복·세는 방식을 바꾸면 노출만 바뀌고 숨은 범주 값은 저장값에 남는다")
  func scheduleChangesKeepHiddenValues() {
    let dDay = self.allCategoriesDDay()
    let (model, _) = makeEditEditor(dDay)
    #expect(model.visibleReminderCategories == [.dDay, .anniversary, .hundredDays])

    // 지난 날짜 → 디데이 알림 숨김, 값은 그대로 저장된다.
    model.solarDayChanged(Self.pastDay)
    #expect(model.visibleReminderCategories == [.anniversary, .hundredDays])
    #expect(model.draft.reminder == dDay.reminder)

    // 되돌리면 다시 보이고 변경 없음.
    model.solarDayChanged(Self.futureDay)
    #expect(model.visibleReminderCategories == [.dDay, .anniversary, .hundredDays])
    #expect(!model.hasChanges)

    // 매년 반복 → 연 단위 숨김.
    model.repeatRuleChanged(.yearly)
    #expect(model.visibleReminderCategories == [.dDay, .hundredDays])
    #expect(model.draft.reminder == dDay.reminder)

    // D+ 는 저장된 매년 반복을 보지 않는다 → 연 단위가 다시 보인다.
    model.countingStyleChanged(.dPlus)
    #expect(model.visibleReminderCategories == [.dDay, .anniversary, .hundredDays])
    #expect(model.draft.reminder == dDay.reminder)

    // 음력으로 바꿔도 양력 변환 날짜로 판단한다 (같은 날이라 노출이 같다).
    model.calendarKindChanged(.lunar)
    #expect(model.visibleReminderCategories == [.dDay, .anniversary, .hundredDays])
    #expect(model.draft.reminder == dDay.reminder)
  }

  @Test("숨은 범주의 스위치·날짜 이벤트는 무시한다")
  func hiddenCategoryEventsIgnored() {
    // 지난 반복 없음 D-day: 디데이 알림이 숨는다.
    let past = self.allCategoriesDDay(date: Self.pastDay)
    let (pastModel, _) = makeEditEditor(past)
    #expect(!pastModel.visibleReminderCategories.contains(.dDay))

    pastModel.reminderCategoryEnabledChanged(.dDay, isEnabled: false)
    pastModel.reminderDayEnabledChanged(category: .dDay, daysBefore: 7, isEnabled: true)
    pastModel.reminderDayEnabledChanged(category: .dDay, daysBefore: 0, isEnabled: false)

    #expect(pastModel.dDayReminder == past.reminder.dDay)
    #expect(!pastModel.hasChanges)

    // 매년 D-day: 연 단위가 숨는다.
    let yearly = self.allCategoriesDDay(repeatRule: .yearly)
    let (yearlyModel, _) = makeEditEditor(yearly)
    #expect(!yearlyModel.visibleReminderCategories.contains(.anniversary))

    yearlyModel.reminderCategoryEnabledChanged(.anniversary, isEnabled: false)
    yearlyModel.reminderDayEnabledChanged(category: .anniversary, daysBefore: 2, isEnabled: true)

    #expect(yearlyModel.anniversaryReminder == yearly.reminder.anniversary)
    #expect(!yearlyModel.hasChanges)
  }

  @Test("범주 스위치·날짜를 바꾸면 저장값에 반영되고 되돌리면 변경 없음", arguments: ReminderCategory.allCases)
  func categoryEventsChangeDraft(category: ReminderCategory) {
    let dDay = self.allCategoriesDDay()
    let (model, _) = makeEditEditor(dDay)

    model.reminderCategoryEnabledChanged(category, isEnabled: false)
    #expect(!model.reminderCategory(category).isEnabled)
    #expect(!self.settings(category, in: model.draft.reminder).isEnabled)
    // 범주를 꺼도 날짜는 남는다.
    #expect(self.settings(category, in: model.draft.reminder).enabledDaysBefore == [0, 30])
    #expect(model.draft.reminder.scheduledDaysBefore(for: category).isEmpty)
    #expect(model.hasChanges)

    model.reminderCategoryEnabledChanged(category, isEnabled: true)
    #expect(!model.hasChanges)

    model.reminderDayEnabledChanged(category: category, daysBefore: 7, isEnabled: true)
    #expect(model.reminderCategory(category).enabledDaysBefore == [0, 7, 30])
    #expect(model.draft.reminder.scheduledDaysBefore(for: category) == [0, 7, 30])
    // 다른 범주는 그대로.
    for other in ReminderCategory.allCases where other != category {
      #expect(self.settings(other, in: model.draft.reminder) == self.settings(other, in: dDay.reminder))
    }
    #expect(model.hasChanges)

    model.reminderDayEnabledChanged(category: category, daysBefore: 7, isEnabled: false)
    #expect(!model.hasChanges)

    // 고정 선택지 밖은 무시.
    model.reminderDayEnabledChanged(category: category, daysBefore: 14, isEnabled: true)
    #expect(!model.hasChanges)
  }

  @Test("전체를 꺼도 범주 값은 남고 저장값에 들어간다")
  func reminderDisabledKeepsCategories() {
    let dDay = self.allCategoriesDDay()
    let (model, _) = makeEditEditor(dDay)

    model.reminderEnabledChanged(false)

    #expect(!model.draft.reminder.isEnabled)
    #expect(model.draft.reminder.dDay == dDay.reminder.dDay)
    #expect(model.draft.reminder.anniversary == dDay.reminder.anniversary)
    #expect(model.draft.reminder.hundredDays == dDay.reminder.hundredDays)
    for category in ReminderCategory.allCases {
      #expect(model.draft.reminder.scheduledDaysBefore(for: category).isEmpty)
    }

    // 전체가 꺼져 있어도 범주·날짜 이벤트는 받는다 (View 가 숨긴다).
    model.reminderCategoryEnabledChanged(.hundredDays, isEnabled: false)
    #expect(!model.draft.reminder.hundredDays.isEnabled)

    model.reminderEnabledChanged(true)
    #expect(model.draft.reminder.scheduledDaysBefore(for: .dDay) == [0, 30])
    #expect(model.draft.reminder.scheduledDaysBefore(for: .hundredDays).isEmpty)
  }
}
