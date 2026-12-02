import Core
import DDayStoreInterface
import Testing
@testable import DDayEditorFeature

/// 알림 입력 전이 규칙 (`EditorReminderState`). 노출·phase 판단은 모델 테스트(`DDayEditorModelReminderCategoryTests`)가 본다.
struct EditorReminderStateTests {
  let saved = EditorSample.reminder([0, 30], anniversary: false, hundredDays: true)

  @Test("처음 값은 받은 설정 그대로이고 settings 로 같은 값을 돌려준다")
  func initial() {
    let state = EditorReminderState(settings: self.saved, followsCountingStyleDefaults: false)

    #expect(state.settings == self.saved)
    #expect(state.category(.hundredDays) == self.saved.hundredDays)
  }

  @Test("전체를 끄면 범주·날짜·시각은 그대로 남는다")
  func disableAll() {
    var state = EditorReminderState(settings: self.saved, followsCountingStyleDefaults: false)

    state.setEnabled(false)

    #expect(state.settings == EditorSample.reminder([0, 30], isEnabled: false, anniversary: false, hundredDays: true))
  }

  @Test("범주 날짜 하나만 바뀌고 선택지 밖 날짜는 무시한다")
  func setDay() {
    var state = EditorReminderState(settings: self.saved, followsCountingStyleDefaults: false)

    state.setDay(category: .anniversary, daysBefore: 7, isEnabled: true)
    state.setDay(category: .anniversary, daysBefore: 0, isEnabled: false)
    state.setDay(category: .anniversary, daysBefore: 5, isEnabled: true)

    #expect(state.anniversary == ReminderCategorySettings(isEnabled: false, enabledDaysBefore: [7, 30]))
    #expect(state.dDay == self.saved.dDay)
    #expect(state.hundredDays == self.saved.hundredDays)
  }

  @Test("기본값을 따라가는 동안 세는 방식에 맞춰 연·100일 단위 켜짐만 바뀌고 날짜는 그대로다")
  func followDefaults() {
    var state = EditorReminderState(settings: self.saved, followsCountingStyleDefaults: true)

    state.countingStyleChanged(to: .dPlus)
    #expect(state.anniversary == ReminderCategorySettings(isEnabled: true, enabledDaysBefore: [0, 30]))
    #expect(state.hundredDays == ReminderCategorySettings(isEnabled: true, enabledDaysBefore: [0, 30]))

    state.countingStyleChanged(to: .dDay)
    #expect(state.anniversary.isEnabled == false)
    #expect(state.hundredDays.isEnabled == false)
    #expect(state.dDay == self.saved.dDay)
  }

  @Test("연·100일 단위 스위치를 바꾸면 그 뒤로 기본값을 따라가지 않는다")
  func stopFollowing() {
    var state = EditorReminderState(settings: self.saved, followsCountingStyleDefaults: true)

    state.setCategoryEnabled(.hundredDays, isEnabled: false)
    state.countingStyleChanged(to: .dPlus)

    #expect(state.followsCountingStyleDefaults == false)
    #expect(state.anniversary.isEnabled == false)
    #expect(state.hundredDays.isEnabled == false)
  }

  @Test("디데이 알림 스위치는 기본값 따라가기를 끄지 않는다")
  func dDaySwitchKeepsFollowing() {
    var state = EditorReminderState(settings: self.saved, followsCountingStyleDefaults: true)

    state.setCategoryEnabled(.dDay, isEnabled: false)

    #expect(state.followsCountingStyleDefaults)
    #expect(state.dDay == ReminderCategorySettings(isEnabled: false, enabledDaysBefore: [0, 30]))
  }

  @Test("기본값을 따라가지 않으면 세는 방식이 바뀌어도 값이 그대로다")
  func notFollowing() {
    var state = EditorReminderState(settings: self.saved, followsCountingStyleDefaults: false)

    state.countingStyleChanged(to: .dPlus)

    #expect(state.settings == self.saved)
  }
}
