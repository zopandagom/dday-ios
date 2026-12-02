import Core
import DDayStoreInterface
import Foundation
import Testing
@testable import DDayStoreImpl

/// 알림 설정 매핑: 범주 필드 쓰기, 옛 행 이어받기, 날짜 정규화.
struct DDayRecordMappingReminderTests {
  private static func dDay(_ draft: DDayDraft) -> DDay {
    DDay(
      id: Sample.id(1),
      title: draft.title,
      schedule: draft.schedule,
      reminder: draft.reminder,
      createdAt: Date(timeIntervalSince1970: 10),
      updatedAt: Date(timeIntervalSince1970: 20),
      showsAge: draft.showsAge
    )
  }

  private static var validFields: DDayRecordFields {
    DDayRecordMapping.fields(of: dDay(Sample.draft(date: Sample.solar(2026, 11, 26))))
  }

  @Test("디데이 알림의 켜진 날짜는 reminderDaysBefore, 나머지 선택지는 reminderDisabledDaysBefore 에 오름차순으로 쓴다")
  func storedReminderFields() {
    let reminder = Sample.reminder(days: [30, 0], anniversaryDays: [2], hundredDayDays: [7])
    let fields = DDayRecordMapping.fields(of: Self.dDay(Sample.draft(reminder: reminder)))
    #expect(fields.reminderDaysBefore == [0, 30])
    #expect(fields.reminderDisabledDaysBefore == [2, 7])
  }

  /// 디데이 = `reminderDDayIsEnabled`·`reminderDaysBefore`, 연 단위 = `reminderAnniversaries`·
  /// `reminderAnniversaryDaysBefore`, 100일 단위 = `reminderEveryHundredDays`·`reminderHundredDayDaysBefore`.
  @Test("범주는 디데이·연 단위·100일 단위의 켜짐·날짜 필드에 각각 쓴다 (날짜는 오름차순)")
  func storedCategoryFields() {
    let reminder = Sample.reminder(
      days: [7, 0],
      dDay: false,
      anniversary: true,
      hundredDays: false,
      anniversaryDays: [30, 2],
      hundredDayDays: []
    )
    let fields = DDayRecordMapping.fields(of: Self.dDay(Sample.draft(reminder: reminder)))
    #expect(fields.reminderDDayIsEnabled == false)
    #expect(fields.reminderDaysBefore == [0, 7])
    #expect(fields.reminderAnniversaries == true)
    #expect(fields.reminderAnniversaryDaysBefore == [2, 30])
    #expect(fields.reminderEveryHundredDays == false)
    #expect(fields.reminderHundredDayDaysBefore == [])
  }

  /// 범주 날짜 필드가 없던 옛 행 (새 필드는 선언 기본값: 디데이 켜짐, 날짜 nil).
  private static func legacyFields(
    countingStyle: String,
    daysBefore: [Int] = [0, 7],
    hundred: Bool = true,
    years: Bool = true
  ) -> DDayRecordFields {
    var fields = Self.validFields
    fields.countingStyle = countingStyle
    fields.reminderDaysBefore = daysBefore
    fields.reminderDDayIsEnabled = true
    fields.reminderEveryHundredDays = hundred
    fields.reminderAnniversaries = years
    fields.reminderAnniversaryDaysBefore = nil
    fields.reminderHundredDayDaysBefore = nil
    return fields
  }

  @Test("범주 날짜 필드가 nil 인 옛 행: 날짜는 reminderDaysBefore 를 세 범주에 복사하고 D-day 방식은 연·100일 단위 꺼짐")
  func legacyDDayRow() throws {
    let fields = Self.legacyFields(countingStyle: "dDay")
    let reminder = try #require(DDayRecordMapping.dDay(from: fields, folderIDs: [], timelineFilter: .all)?.reminder)
    #expect(reminder.dDay == ReminderCategorySettings(isEnabled: true, enabledDaysBefore: [0, 7]))
    #expect(reminder.anniversary == ReminderCategorySettings(isEnabled: false, enabledDaysBefore: [0, 7]))
    #expect(reminder.hundredDays == ReminderCategorySettings(isEnabled: false, enabledDaysBefore: [0, 7]))
    // 저장하지 않으면 다시 읽어도 같다.
    #expect(DDayRecordMapping.dDay(from: fields, folderIDs: [], timelineFilter: .all)?.reminder == reminder)
  }

  @Test("범주 날짜 필드가 nil 인 옛 D+·1일째 행은 옛 기념일 토글 값을 이어받는다", arguments: ["dPlus", "dayOne"])
  func legacyMilestoneRowKeepsToggles(countingStyle: String) throws {
    for hundred in [false, true] {
      for years in [false, true] {
        let fields = Self.legacyFields(countingStyle: countingStyle, hundred: hundred, years: years)
        let reminder = try #require(DDayRecordMapping.dDay(from: fields, folderIDs: [], timelineFilter: .all)?.reminder)
        #expect(reminder.dDay == ReminderCategorySettings(isEnabled: true, enabledDaysBefore: [0, 7]))
        #expect(reminder.anniversary == ReminderCategorySettings(isEnabled: years, enabledDaysBefore: [0, 7]))
        #expect(reminder.hundredDays == ReminderCategorySettings(isEnabled: hundred, enabledDaysBefore: [0, 7]))
      }
    }
  }

  @Test("범주 날짜 필드가 있으면(빈 배열 포함) D-day 방식이어도 저장된 켜짐 그대로")
  func storedCategoryDaysWinForDDay() throws {
    var fields = Self.legacyFields(countingStyle: "dDay")
    fields.reminderAnniversaryDaysBefore = []
    fields.reminderHundredDayDaysBefore = [30, 2]
    let reminder = try #require(DDayRecordMapping.dDay(from: fields, folderIDs: [], timelineFilter: .all)?.reminder)
    #expect(reminder.anniversary == ReminderCategorySettings(isEnabled: true, enabledDaysBefore: []))
    #expect(reminder.hundredDays == ReminderCategorySettings(isEnabled: true, enabledDaysBefore: [2, 30]))
    #expect(reminder.dDay == ReminderCategorySettings(isEnabled: true, enabledDaysBefore: [0, 7]))
  }

  @Test("선택지 밖 값(음수·1·14·366)과 꺼진 필드는 읽을 때 버리고 켜진 필드의 선택지만 켠다")
  func dropsUnknownDaysOnRead() {
    var fields = Self.validFields
    fields.reminderDaysBefore = [7, -3, 0, 7, 14, 366, 1]
    fields.reminderDisabledDaysBefore = [3, 30]
    fields.reminderAnniversaryDaysBefore = [-1, 2, 365]
    fields.reminderHundredDayDaysBefore = [14, 30]
    let reminder = DDayRecordMapping.dDay(from: fields, folderIDs: [], timelineFilter: .all)?.reminder
    #expect(reminder?.dDay.enabledDaysBefore == [0, 7])
    #expect(reminder?.anniversary.enabledDaysBefore == [2])
    #expect(reminder?.hundredDays.enabledDaysBefore == [30])
  }

  @Test("켜진·꺼진 필드에 같은 날이 있으면 켜짐으로 읽는다")
  func overlappingDaysReadAsEnabled() {
    var fields = Self.validFields
    fields.reminderDaysBefore = [2]
    fields.reminderDisabledDaysBefore = [2, 7]
    let reminder = DDayRecordMapping.dDay(from: fields, folderIDs: [], timelineFilter: .all)?.reminder
    #expect(reminder?.dDay.enabledDaysBefore == [2])
  }

  @Test("꺼진 날짜 필드가 빈 행은 디데이 알림 날짜를 기본값과 같게 읽고 30일 전은 꺼짐이다")
  func legacyRowReadsThirtyDaysBeforeAsOff() {
    var fields = Self.validFields
    fields.reminderDaysBefore = [0, 2, 7]
    fields.reminderDisabledDaysBefore = []
    let reminder = DDayRecordMapping.dDay(from: fields, folderIDs: [], timelineFilter: .all)?.reminder
    #expect(reminder?.dDay.enabledDaysBefore == ReminderSettings.default.dDay.enabledDaysBefore)
    #expect(reminder?.dDay.enabledDaysBefore.contains(30) == false)
    #expect(reminder?.scheduledDaysBefore(for: .dDay) == [0, 2, 7])
  }

  @Test("디데이 알림의 꺼진 필드에만 있는 날짜는 꺼짐으로 읽는다")
  func disabledFieldAloneIsOff() {
    var fields = Self.validFields
    fields.reminderDaysBefore = []
    fields.reminderDisabledDaysBefore = [0, 2, 7, 30]
    let reminder = DDayRecordMapping.dDay(from: fields, folderIDs: [], timelineFilter: .all)?.reminder
    #expect(reminder?.dDay.enabledDaysBefore.isEmpty == true)
  }
}
