import Core
import DDayStoreInterface
import DesignSystem
import SwiftUI

/// 편집 화면의 알림 섹션들.
/// - "알림" 섹션: [알림 받기] 전체 스위치, 켜져 있으면 [알림 시간]. `showsNotificationDeniedNotice` 면 footer 에 안내와 [설정 열기].
/// - 전체가 켜져 있으면 보이는 범주(`visibleReminderCategories`)마다 섹션 하나: 범주 스위치, 켜져 있으면 고정 날짜 4개.
///   footer 는 연 단위·100일 단위에만 설명 한 줄.
/// 숨겨도 값은 남는다 (모델이 숨은 범주 값도 저장한다).
struct DDayEditorReminderSection: View {
  let model: DDayEditorModel
  @Environment(\.timeZone) private var timeZone

  var body: some View {
    Section {
      Toggle(isOn: Binding(
        get: { self.model.reminderIsEnabled },
        set: { self.model.reminderEnabledChanged($0) }
      )) {
        Text(DDayEditorText.reminderEnabled)
      }
      if self.model.reminderIsEnabled {
        DatePicker(
          selection: Binding(
            get: { EditorDateConversion.date(from: self.model.reminderTime, in: self.timeZone) },
            set: { self.model.reminderTimeChanged(EditorDateConversion.timeOfDay(from: $0, in: self.timeZone)) }
          ),
          displayedComponents: .hourAndMinute
        ) {
          Text(DDayEditorText.reminderTime)
        }
      }
    } header: {
      Text(DDayEditorText.reminderSection)
    } footer: {
      if self.model.showsNotificationDeniedNotice {
        VStack(alignment: .leading, spacing: 8) {
          Text(DDayEditorText.notificationDenied)
          Button {
            self.model.notificationSettingsButtonTapped()
          } label: {
            Text(DDayEditorText.openNotificationSettings)
          }
          .appTextButton()
        }
      }
    }

    if self.model.reminderIsEnabled {
      ForEach(self.model.visibleReminderCategories, id: \.self) { category in
        self.categorySection(category)
      }
    }
  }

  private func categorySection(_ category: ReminderCategory) -> some View {
    Section {
      Toggle(isOn: Binding(
        get: { self.model.reminderCategory(category).isEnabled },
        set: { self.model.reminderCategoryEnabledChanged(category, isEnabled: $0) }
      )) {
        Text(DDayEditorText.reminderCategory(category))
      }
      // 범주를 꺼도 날짜 값은 남는다 (숨기기만 한다).
      if self.model.reminderCategory(category).isEnabled {
        ForEach(DDayEditorModel.reminderDayChoices, id: \.self) { daysBefore in
          Toggle(isOn: Binding(
            get: { self.model.reminderCategory(category).enabledDaysBefore.contains(daysBefore) },
            set: { self.model.reminderDayEnabledChanged(category: category, daysBefore: daysBefore, isEnabled: $0) }
          )) {
            Text(DDayEditorText.reminderDay(daysBefore))
          }
        }
      }
    } footer: {
      if let footer = DDayEditorText.reminderCategoryFooter(category) {
        Text(footer)
      }
    }
  }
}
