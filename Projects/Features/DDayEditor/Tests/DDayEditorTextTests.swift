import Core
import Foundation
import Testing
@testable import DDayEditorFeature

struct DDayEditorTextTests {
  static let korean = Locale(identifier: "ko_KR")
  static let english = Locale(identifier: "en_US")

  func text(_ resource: LocalizedStringResource, _ locale: Locale) -> String {
    DDayEditorText.localized(resource, locale: locale)
  }

  @Test(
    "알림 날짜 이름",
    arguments: [
      (0, "당일", "On the Day"),
      (2, "2일 전", "2 Days Before"),
      (7, "7일 전", "7 Days Before"),
      (30, "30일 전", "30 Days Before"),
    ]
  )
  func reminderDayLabels(daysBefore: Int, korean: String, english: String) {
    #expect(self.text(DDayEditorText.reminderDay(daysBefore), Self.korean) == korean)
    #expect(self.text(DDayEditorText.reminderDay(daysBefore), Self.english) == english)
  }

  @Test("음력 날짜와 윤달 (Home 과 같은 모양)")
  func lunarDateText() {
    let normal = EditorSample.lunar(2027, 8, 15)
    let leap = EditorSample.lunar(2025, 6, 29, leap: true)

    #expect(self.text(DDayEditorText.lunarDate(normal), Self.korean) == "음력 2027년 8월 15일")
    #expect(self.text(DDayEditorText.lunarDate(normal), Self.english) == "Lunar 8/15/2027")
    #expect(self.text(DDayEditorText.lunarDate(leap), Self.korean) == "음력 2025년 윤6월 29일")
    #expect(self.text(DDayEditorText.lunarDate(leap), Self.english) == "Lunar leap 6/29/2025")
  }

  @Test("날짜 아래 환산 줄: 양력은 음력으로, 음력은 양력으로")
  func convertedDateText() {
    let solar = DDayDate.solar(EditorSample.day(2025, 8, 22))
    let lunar = DDayDate.lunar(EditorSample.lunar(2025, 6, 29, leap: true))

    #expect(DDayEditorText.convertedDateText(solar, locale: Self.korean) == "음력 2025년 윤6월 29일")
    #expect(DDayEditorText.convertedDateText(lunar, locale: Self.korean) == "2025년 8월 22일")
    #expect(DDayEditorText.convertedDateText(lunar, locale: Self.english) == "August 22, 2025")
  }

  @Test("숫자에 자릿수 구분 기호를 넣지 않는다")
  func numbersHaveNoGrouping() {
    #expect(self.text(DDayEditorText.yearValue(2025), Self.korean) == "2025년")
    #expect(self.text(DDayEditorText.yearValue(2025), Self.english) == "2025")
    #expect(self.text(DDayEditorText.monthValue(11), Self.korean) == "11월")
    #expect(self.text(DDayEditorText.dayValue(30), Self.korean) == "30일")
  }

  @Test("세는 방식·반복·달력 이름 (ko·en)")
  func countingRepeatCalendarLabels() {
    #expect(self.text(DDayEditorText.counting(.dDay), Self.korean) == "남은 날 (D-day)")
    #expect(self.text(DDayEditorText.counting(.dPlus), Self.english) == "Days Since (D+)")
    // 1일째는 선택지가 아니라 [지난 날] 아래 Toggle 이다.
    #expect(self.text(DDayEditorText.counting(.dayOne), Self.korean) == "지난 날 (D+)")
    #expect(self.text(DDayEditorText.repeatRule(.none), Self.korean) == "반복 없음")
    #expect(self.text(DDayEditorText.repeatRule(.yearly), Self.english) == "Every Year")
    #expect(self.text(DDayEditorText.calendarKind(.solar), Self.korean) == "양력")
    #expect(self.text(DDayEditorText.calendarKind(.lunar), Self.english) == "Lunar")
  }

  @Test("알림 권한 거부 안내·설정 열기 문구 (ko·en)")
  func notificationDeniedLabels() {
    #expect(self.text(DDayEditorText.notificationDenied, Self.korean)
      == "알림이 꺼져 있어요. 설정에서 알림을 허용하면 이 디데이 알림을 받을 수 있어요.")
    #expect(self.text(DDayEditorText.notificationDenied, Self.english)
      == "Notifications are turned off. Allow them in Settings to get reminders for this D-Day.")
    #expect(self.text(DDayEditorText.openNotificationSettings, Self.korean) == "설정 열기")
    #expect(self.text(DDayEditorText.openNotificationSettings, Self.english) == "Open Settings")
  }

  @Test("알림 범주 이름·설명 문구 (ko·en), 디데이 알림은 설명이 없다")
  func reminderCategoryLabels() throws {
    #expect(self.text(DDayEditorText.reminderEnabled, Self.korean) == "알림 받기")
    #expect(self.text(DDayEditorText.reminderTime, Self.korean) == "알림 시간")
    #expect(self.text(DDayEditorText.reminderTime, Self.english) == "Time")
    #expect(self.text(DDayEditorText.reminderCategory(.dDay), Self.korean) == "디데이 알림")
    #expect(self.text(DDayEditorText.reminderCategory(.dDay), Self.english) == "D-Day Reminders")
    #expect(self.text(DDayEditorText.reminderCategory(.anniversary), Self.korean) == "연 단위 알림")
    #expect(self.text(DDayEditorText.reminderCategory(.anniversary), Self.english) == "Yearly Reminders")
    #expect(self.text(DDayEditorText.reminderCategory(.hundredDays), Self.korean) == "100일 단위 알림")
    #expect(self.text(DDayEditorText.reminderCategory(.hundredDays), Self.english) == "100-Day Reminders")

    #expect(DDayEditorText.reminderCategoryFooter(.dDay) == nil)
    let anniversaryFooter = try #require(DDayEditorText.reminderCategoryFooter(.anniversary))
    #expect(self.text(anniversaryFooter, Self.korean) == "디데이 날짜부터 1주년·2주년…에 알려 드려요.")
    #expect(self.text(anniversaryFooter, Self.english) == "Reminds you on each anniversary of the date.")
    let hundredDaysFooter = try #require(DDayEditorText.reminderCategoryFooter(.hundredDays))
    #expect(self.text(hundredDaysFooter, Self.korean) == "디데이 날짜부터 100일·200일…에 알려 드려요.")
    #expect(self.text(hundredDaysFooter, Self.english) == "Reminds you every 100 days from the date.")
  }

  @Test("나이 표시 문구 (ko·en)")
  func ageLabels() {
    #expect(self.text(DDayEditorText.ageToggle, Self.korean) == "나이 표시")
    #expect(self.text(DDayEditorText.ageToggle, Self.english) == "Show Age")
    #expect(self.text(DDayEditorText.ageFooter, Self.korean) == "태어난 날짜로 입력하면 목록과 상세에 나이를 보여 줘요.")
    #expect(self
      .text(DDayEditorText.ageFooter, Self.english) ==
      "Enter the date of birth to show the age in the list and details.")
  }

  @Test("알림창 제목·메시지")
  func alertTexts() {
    #expect(self.text(DDayEditorText.alertTitle(.notFoundOnSave), Self.korean) == "이미 지워진 디데이예요")
    #expect(self.text(DDayEditorText.alertMessage(.notFoundOnSave), Self.korean) == "새로 저장할까요?")
    #expect(self.text(DDayEditorText.alertTitle(.saveFailed), Self.korean) == "저장하지 못했어요")
    #expect(self.text(DDayEditorText.alertTitle(nil), Self.english) == "Couldn't Save")
    #expect(self.text(DDayEditorText.alertTitle(.deleteFailed), Self.english) == "Couldn't Delete")
  }

  @Test("사진·자르기 문구 (ko·en)")
  func photoTexts() {
    let expected: [ExpectedText] = [
      ExpectedText(DDayEditorText.photoSection, "사진", "Photo"),
      ExpectedText(DDayEditorText.photoAdd, "사진 추가", "Add Photo"),
      ExpectedText(DDayEditorText.photoChange, "사진 바꾸기", "Change Photo"),
      ExpectedText(DDayEditorText.photoRemove, "사진 지우기", "Remove Photo"),
      ExpectedText(DDayEditorText.photoLoading, "사진을 불러오는 중…", "Loading photo…"),
      ExpectedText(DDayEditorText.photoPreview, "선택한 사진", "Selected photo"),
      ExpectedText(DDayEditorText.cropTitle, "사진 자르기", "Crop Photo"),
      ExpectedText(DDayEditorText.cropDone, "완료", "Done"),
      ExpectedText(DDayEditorText.cropHint, "끌어서 옮기고 두 손가락으로 확대하세요.", "Drag to move, pinch to zoom."),
      ExpectedText(
        DDayEditorText.cropRenderFailed,
        "사진을 만들지 못했어요. 다시 시도해 주세요.",
        "Couldn't prepare the photo. Please try again."
      ),
      ExpectedText(
        DDayEditorText.photoFooter(.loadFailed),
        "사진을 불러오지 못했어요. 다른 사진을 골라 주세요.",
        "Couldn't load this photo. Please choose another one."
      ),
      ExpectedText(
        DDayEditorText.photoFooter(.tooLarge),
        "사진이 너무 커서 쓸 수 없어요. 다른 사진을 골라 주세요.",
        "This photo is too large. Please choose another one."
      ),
      ExpectedText(DDayEditorText.photoFooter(nil), "사진은 이 기기에만 저장돼요.", "Photos are stored only on this device."),
      ExpectedText(
        DDayEditorText.photoFooter(.renderFailed),
        "사진은 이 기기에만 저장돼요.",
        "Photos are stored only on this device."
      ),
    ]
    for item in expected {
      #expect(self.text(item.resource, Self.korean) == item.korean)
      #expect(self.text(item.resource, Self.english) == item.english)
    }
  }

  @Test("이미 지워진 디데이 알림 본문: 저장된 사진도 잃었으면 사진 문구")
  func notFoundPhotoLostMessage() {
    #expect(self.text(DDayEditorText.alertMessage(.notFoundOnSave, isStoredPhotoLost: false), Self.korean)
      == "새로 저장할까요?")
    #expect(self.text(DDayEditorText.alertMessage(.notFoundOnSave, isStoredPhotoLost: true), Self.korean)
      == "이 디데이는 사진과 함께 이미 지워졌어요. 새로 저장하면 사진 없이 저장돼요.")
    #expect(self.text(DDayEditorText.alertMessage(.notFoundOnSave, isStoredPhotoLost: true), Self.english)
      == "This D-Day and its photo were already deleted. Saving as new will save it without the photo.")
    #expect(self.text(DDayEditorText.alertMessage(.saveFailed, isStoredPhotoLost: true), Self.korean)
      == self.text(DDayEditorText.alertMessage(.saveFailed), Self.korean))
  }

  @Test("받은 공유 링크: 편집 안내 줄과 알림창 제목·본문·버튼 (ko·en)")
  func shareLinkTexts() {
    let items = [
      ExpectedText(
        DDayEditorText.shareLinkNotice,
        "링크로 받은 디데이예요. 내용을 확인하고 저장해 주세요.",
        "This D-Day came from a shared link. Check it and save it."
      ),
      ExpectedText(ShareLinkAlert.invalid.title, "디데이 링크를 열 수 없어요", "Couldn't Open This D-Day Link"),
      ExpectedText(
        ShareLinkAlert.invalid.message,
        "링크가 잘렸거나 잘못된 것 같아요. 보낸 사람에게 다시 보내 달라고 해 주세요.",
        "The link may be incomplete or broken. Ask the sender to share it again."
      ),
      ExpectedText(ShareLinkAlert.newerVersion.title, "앱 업데이트가 필요해요", "Update Required"),
      ExpectedText(
        ShareLinkAlert.newerVersion.message,
        "새 버전의 디데이 앱에서 만든 링크예요. App Store 에서 앱을 업데이트한 뒤 링크를 다시 열어 주세요.",
        "This link was made with a newer version of D-Day. Update the app from the App Store, then open the link again."
      ),
      ExpectedText(ShareLinkAlert.invalid.confirm, "확인", "OK"),
      ExpectedText(ShareLinkAlert.newerVersion.confirm, "확인", "OK"),
    ]
    for item in items {
      #expect(self.text(item.resource, Self.korean) == item.korean)
      #expect(self.text(item.resource, Self.english) == item.english)
    }
  }
}

/// 문구 하나의 기대값 (ko·en).
private struct ExpectedText {
  let resource: LocalizedStringResource
  let korean: String
  let english: String

  init(_ resource: LocalizedStringResource, _ korean: String, _ english: String) {
    self.resource = resource
    self.korean = korean
    self.english = english
  }
}
