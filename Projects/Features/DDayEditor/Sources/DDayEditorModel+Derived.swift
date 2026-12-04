import Core
import DDayStoreInterface
import Foundation
import PhotoInterface

public extension DDayEditorModel {
  // MARK: - 파생 값

  /// 화면 제목용: 추가 모드로 열었는지.
  internal var isAddMode: Bool { self.mode == .add }

  var hasChanges: Bool { self.draft != self.initialDraft }
  /// 끌어내려 닫기를 막는다 (`interactiveDismissDisabled`). 사진 처리 중에도 막는다.
  var isDismissDisabled: Bool { self.isBusy || self.hasChanges || self.isPhotoBusy }

  /// 닫을 때 알릴 결과: 원래 디데이가 없다고 알았으면 지워진 것으로, 아니면 취소.
  internal var closeOutcome: DDayEditorOutcome {
    if self.isOriginalMissing, case let .edit(original) = self.mode {
      return .deleted(original.id)
    }
    return .cancelled
  }

  // MARK: - 폴더

  /// 고를 수 있는 폴더 (열 때 받은 값, 바뀌지 않는다).
  var folders: [DDayFolder] { self.folderSelection.folders }
  /// 고른 폴더. nil 이면 미분류. 늘 nil 이거나 `folders` 안의 id.
  var folderID: UUID? { self.folderSelection.folderID }

  var calendarKind: CalendarKind {
    switch self.date {
    case .solar: .solar
    case .lunar: .lunar
    }
  }

  /// 앞뒤 공백을 정리하면 빈 제목.
  var isTitleEmpty: Bool { Self.trimmed(self.title).isEmpty }
  /// 사진 처리 중에는 저장하지 않는다.
  var canSave: Bool { !self.isTitleEmpty && self.phase == .editing && self.photoStep == .idle }
  var isBusy: Bool { self.phase == .saving || self.phase == .deleting }

  // MARK: - 알림

  /// 알림 전체 스위치. 꺼도 범주·날짜·시각 값은 남긴다.
  var reminderIsEnabled: Bool { self.reminder.isEnabled }
  /// 공통 알림 시각.
  var reminderTime: TimeOfDay { self.reminder.time }
  /// 범주별 알림 (켜짐 + 켜진 날짜). 화면에 숨은 범주(`visibleReminderCategories` 밖)도 값은 남기고 저장한다.
  var dDayReminder: ReminderCategorySettings { self.reminder.dDay }
  var anniversaryReminder: ReminderCategorySettings { self.reminder.anniversary }
  var hundredDayReminder: ReminderCategorySettings { self.reminder.hundredDays }

  /// 범주 하나의 알림 값 (숨은 범주도 값은 그대로 있다).
  func reminderCategory(_ category: ReminderCategory) -> ReminderCategorySettings {
    self.reminder.category(category)
  }

  /// 보이는 범주 (표시 순서 = `ReminderCategory.allCases`): 지금 날짜·반복·세는 방식에 적용되는 범주
  /// (`ReminderCategory.isApplicable(to:today:)`, 계획기·권한 요청과 같은 규칙). 오늘은 열 때 받은 `today`.
  var visibleReminderCategories: [ReminderCategory] {
    let schedule = self.schedule
    return ReminderCategory.allCases.filter { $0.isApplicable(to: schedule, today: self.today) }
  }

  /// 알림 섹션의 권한 거부 안내·[설정 열기]: 거부 상태이고 예약할 알림이 있을 때만
  /// (`ReminderSettings.hasScheduledReminders(for:today:)`, 예약·권한 요청과 같은 기준).
  var showsNotificationDeniedNotice: Bool {
    guard self.isNotificationDenied else { return false }
    return self.reminderSettings.hasScheduledReminders(for: self.schedule, today: self.today)
  }

  /// 알림 날짜 줄의 표시 순서: 30일 전 → 7일 전 → 2일 전 → 당일.
  static let reminderDayChoices: [Int] = ReminderSettings.daysBeforeChoices.reversed()

  // MARK: - 사진

  /// 추가: `.none`, 수정: 저장된 사진이 있으면 `.stored`.
  var photo: EditorPhoto { self.photoState.photo }
  var photoStep: PhotoStep { self.photoState.step }
  var photoNotice: PhotoNotice? { self.photoState.notice }

  /// 저장할 사진 변경. none: 처음 사진이 있었으면 `.remove` 아니면 `.keep` / stored: `.keep` / new: `.replace`.
  var photoChange: DDayPhotoChange {
    switch self.photo {
    case .none: self.originalPhoto == nil ? .keep : .remove
    case .stored: .keep
    case let .new(cardPhoto): .replace(cardPhoto)
    }
  }

  /// 미리보기 썸네일 JPEG. 사진이 없으면 nil.
  var photoPreviewThumbnail: Data? {
    switch self.photo {
    case .none: nil
    case let .stored(photo): photo.thumbnail
    case let .new(cardPhoto): cardPhoto.thumbnail
    }
  }

  var hasPhoto: Bool { self.photo != .none }
  var isPhotoBusy: Bool { self.photoStep != .idle }
  var canPickPhoto: Bool { self.phase == .editing && self.photoState.isIdle }

  /// 자르기·만들기 중인 작업 이미지.
  var cropImage: PhotoWorkingImage? {
    switch self.photoStep {
    case let .cropping(image), let .rendering(image): image
    case .idle, .loading: nil
    }
  }

  /// 자르기 화면 push. 버리기 확인창이 떠 있는 동안은 미룬다.
  var isCropPresented: Bool { self.cropImage != nil && !self.isDiscardConfirmationPresented }
  var isRendering: Bool {
    if case .rendering = self.photoStep {
      return true
    }
    return false
  }

  /// "이미 지워진 디데이" 알림 본문을 사진 문구로 할지: 저장된 사진을 잃었고 지금도 사진이 없을 때만.
  var isPhotoLostMessageShown: Bool { self.isStoredPhotoLost && self.photo == .none }

  /// 저장할 값: 제목 정리, 알림은 `ReminderSettings` 가 정규화.
  internal var draft: DDayDraft {
    DDayDraft(
      title: Self.trimmed(self.title),
      schedule: self.schedule,
      reminder: self.reminderSettings,
      photo: self.photoChange,
      folderID: self.folderSelection.savedFolderID,
      showsAge: self.showsAge
    )
  }

  /// 지금 입력의 날짜·반복·세는 방식·당일 포함 (D-day 방식이 아니면 `DDaySchedule` 가 당일 포함을 false 로 정규화).
  internal var schedule: DDaySchedule {
    DDaySchedule(
      date: self.date,
      repeatRule: self.repeatRule,
      countingStyle: self.countingStyle,
      includesStartDay: self.includesStartDay
    )
  }

  /// 세는 방식 Picker 의 선택지: [남은 날]·[지난 날]. 시작일을 1일로 세기(`.dayOne`)는 [지난 날] 아래 Toggle 이다.
  var countingChoices: [CountingStyle] { [.dDay, .dPlus] }

  /// Picker 에 보일 선택지 (`.dayOne` 은 [지난 날]).
  var countingChoice: CountingStyle {
    switch self.countingStyle {
    case .dDay: .dDay
    case .dPlus, .dayOne: .dPlus
    }
  }

  /// 저장할 알림 값. 숨은 범주 값도 그대로 넣는다.
  internal var reminderSettings: ReminderSettings { self.reminder.settings }

  /// 음력 선택기의 선택지. 양력이면 같은 날의 음력 기준.
  internal var lunarChoices: LunarPickerOptions.Choices {
    switch self.date {
    case let .lunar(lunar):
      return LunarPickerOptions.choices(for: lunar)
    case let .solar(day):
      let lunar = KoreanLunarCalendar.lunarDate(from: day)
        ?? LunarPickerOptions.normalized(year: day.year, month: 1, isLeapMonth: false, day: 1)
      return LunarPickerOptions.choices(for: lunar)
    }
  }

  // MARK: - 처음 값

  /// init 이 채우는 처음 입력. 추가 모드는 기본값(날짜는 `initialDate`, 없으면 오늘을 지원 범위로 맞춤), 수정 모드는 저장값(날짜는 고를 수 있게 맞춤).
  internal struct InitialInput {
    let title: String
    let date: DDayDate
    /// 반복 규칙·세는 방식의 출처 (`date` 는 맞추기 전 값일 수 있어 따로 둔다).
    let schedule: DDaySchedule
    let reminder: ReminderSettings
    let isEditingExisting: Bool
    let isDateAdjusted: Bool
    let photo: DDayPhoto?
    let showsAge: Bool
    /// `hasChanges` 의 기준 (폴더는 init 이 채운다). 수정 모드는 제목만 정리하고 날짜는 맞추기 전 저장값이라,
    /// 맞췄으면 hasChanges 가 true 여서 말없이 덮지 않는다.
    let draft: DDayDraft
  }

  /// - Parameter initialDate: 추가 모드의 시작 날짜 (nil 이면 `today`). 수정 모드는 무시한다.
  /// - Parameter sharedContent: 받은 공유 링크의 내용. 추가 모드에서만 쓰고 `initialDate` 보다 우선한다.
  internal static func initialInput(
    mode: DDayEditorMode,
    today: CalendarDay,
    initialDate: CalendarDay? = nil,
    sharedContent: DDayShareContent? = nil
  ) -> InitialInput {
    switch mode {
    case .add:
      if let sharedContent {
        return self.sharedInput(sharedContent)
      }
      // 처음 세는 방식(`DDaySchedule` 기본값 D-day)의 새 디데이 기본값.
      let reminder = ReminderSettings.defaults(for: .dDay)
      let date = DDayDate.solar(self.clampedSolar(initialDate ?? today))
      let schedule = DDaySchedule(date: date)
      return InitialInput(
        title: "",
        date: date,
        schedule: schedule,
        reminder: reminder,
        isEditingExisting: false,
        isDateAdjusted: false,
        photo: nil,
        showsAge: false,
        draft: DDayDraft(title: "", schedule: schedule, reminder: reminder, showsAge: false)
      )
    case let .edit(dDay):
      let (date, isAdjusted) = self.selectable(dDay.schedule.date)
      return InitialInput(
        title: dDay.title,
        date: date,
        schedule: dDay.schedule,
        reminder: dDay.reminder,
        isEditingExisting: true,
        isDateAdjusted: isAdjusted,
        photo: dDay.photo,
        showsAge: dDay.showsAge,
        draft: DDayDraft(
          title: self.trimmed(dDay.title),
          schedule: dDay.schedule,
          reminder: dDay.reminder,
          showsAge: dDay.showsAge
        )
      )
    }
  }

  /// 받은 공유 링크로 여는 추가 모드의 처음 입력: 받은 제목·날짜·반복·세는 방식(당일 포함 옵션 포함), 알림은 그 세는 방식의 기본값, 나이·사진 없음.
  /// `draft` 도 이 값이라 `hasChanges == false` 로 시작한다 (열자마자 닫아도 확인 없음, 링크를 다시 열면 된다).
  /// 읽기(`DDayShareLink`)가 고를 수 있는 날짜만 통과시키므로 날짜는 보통 그대로이고, 맞췄으면 `isDateAdjusted` 로 알린다 (방어).
  private static func sharedInput(_ content: DDayShareContent) -> InitialInput {
    let (date, isAdjusted) = self.selectable(content.schedule.date)
    let schedule = DDaySchedule(
      date: date,
      repeatRule: content.schedule.repeatRule,
      countingStyle: content.schedule.countingStyle,
      includesStartDay: content.schedule.includesStartDay
    )
    let reminder = ReminderSettings.defaults(for: schedule.countingStyle)
    return InitialInput(
      title: content.title,
      date: date,
      schedule: schedule,
      reminder: reminder,
      isEditingExisting: false,
      isDateAdjusted: isAdjusted,
      photo: nil,
      showsAge: false,
      draft: DDayDraft(title: self.trimmed(content.title), schedule: schedule, reminder: reminder, showsAge: false)
    )
  }

  // MARK: - 날짜·제목 정리

  internal static func trimmed(_ text: String) -> String {
    text.trimmingCharacters(in: .whitespacesAndNewlines)
  }

  internal static func clampedSolar(_ day: CalendarDay) -> CalendarDay {
    let range = KoreanLunarCalendar.supportedSolarRange
    return min(max(day, range.lowerBound), range.upperBound)
  }

  /// 고를 수 있는 날짜로 맞춘 값과 맞췄는지.
  internal static func selectable(_ date: DDayDate) -> (DDayDate, Bool) {
    switch date {
    case let .solar(day):
      let clamped = self.clampedSolar(day)
      return (.solar(clamped), clamped != day)
    case let .lunar(lunar):
      guard KoreanLunarCalendar.solarDay(from: lunar) == nil else { return (date, false) }
      let normalized = LunarPickerOptions.normalized(
        year: lunar.year,
        month: lunar.month,
        isLeapMonth: lunar.isLeapMonth,
        day: lunar.day
      )
      return (.lunar(normalized), true)
    }
  }
}
