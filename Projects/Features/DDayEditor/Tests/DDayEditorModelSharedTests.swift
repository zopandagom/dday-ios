import Core
import DDayStoreInterface
import DDayStoreTesting
import Foundation
import Testing
@testable import DDayEditorFeature

/// 받은 링크 내용 샘플 (`@Test` 인자로 쓰려고 MainActor 밖에 둔다).
private enum SharedSample {
  static let solarContent = DDayShareContent(
    title: "우리 100일",
    schedule: DDaySchedule(date: .solar(EditorSample.day(2026, 3, 1)))
  )
  static let leapContent = DDayShareContent(
    title: "윤달 기념일 🎉",
    schedule: DDaySchedule(date: .lunar(EditorSample.lunar(2023, 2, 15, leap: true)), repeatRule: .yearly)
  )
  static let dPlusContent = DDayShareContent(
    title: "만난 날",
    schedule: DDaySchedule(date: .solar(EditorSample.day(2025, 5, 1)), countingStyle: .dPlus)
  )
}

/// 받은 공유 링크의 내용으로 여는 추가 모드 (`sharedContent`).
@MainActor
struct DDayEditorModelSharedTests {
  let recorder = OutcomeRecorder()

  @Test(
    "받은 제목·날짜·반복·세는 방식이 채워지고 알림은 그 세는 방식의 기본값, 나이·사진 없음으로 시작한다",
    arguments: [SharedSample.solarContent, SharedSample.leapContent, SharedSample.dPlusContent]
  )
  func startsWithSharedContent(content: DDayShareContent) {
    let model = makeEditor(.add, sharedContent: content, folders: EditorSample.folders)

    #expect(model.title == content.title)
    #expect(model.date == content.schedule.date)
    #expect(model.repeatRule == content.schedule.repeatRule)
    #expect(model.countingStyle == content.schedule.countingStyle)
    #expect(model.reminderSettings == ReminderSettings.defaults(for: content.schedule.countingStyle))
    #expect(!model.showsAge)
    #expect(model.photo == .none)
    #expect(!model.isDateAdjusted)
    #expect(model.isFromShareLink)
    #expect(!model.isEditingExisting)
    #expect(model.canSave)
  }

  @Test("폴더는 미분류로 시작하고 변경 없음이라 바로 [취소] 하면 확인 없이 닫힌다")
  func startsUnfiledWithoutChanges() {
    let model = makeEditor(
      .add,
      sharedContent: SharedSample.leapContent,
      folders: EditorSample.folders,
      recorder: self.recorder
    )

    #expect(model.folderID == nil)
    #expect(!model.hasChanges)
    #expect(!model.isDismissDisabled)

    model.cancelButtonTapped()

    #expect(!model.isDiscardConfirmationPresented)
    #expect(self.recorder.outcomes == [.cancelled])
  }

  @Test("initialDate 보다 받은 내용이 우선한다")
  func sharedContentWinsOverInitialDate() {
    let model = makeEditor(.add, initialDate: EditorSample.day(2027, 1, 1), sharedContent: SharedSample.solarContent)

    #expect(model.date == SharedSample.solarContent.schedule.date)
    #expect(model.title == SharedSample.solarContent.title)
  }

  @Test("수정 모드에서는 받은 내용을 무시한다")
  func editModeIgnoresSharedContent() {
    let dDay = EditorSample.dDay()
    let model = makeEditor(.edit(dDay), sharedContent: SharedSample.solarContent)

    #expect(model.title == dDay.title)
    #expect(model.date == dDay.schedule.date)
    #expect(!model.isFromShareLink)
    #expect(!model.hasChanges)
  }

  @Test("받은 내용 없이 연 추가 모드는 안내 줄이 없다")
  func plainAddIsNotFromShareLink() {
    #expect(!makeEditor(.add).isFromShareLink)
  }

  @Test("고를 수 없는 날짜가 오면 가까운 값으로 맞추고 알린다 (방어)")
  func adjustsUnselectableDate() {
    let content = DDayShareContent(
      title: "x",
      schedule: DDaySchedule(date: .solar(EditorSample.day(2051, 1, 1)))
    )
    let model = makeEditor(.add, sharedContent: content)

    #expect(model.date == .solar(EditorSample.day(2050, 12, 31)))
    #expect(model.isDateAdjusted)
  }

  @Test("저장하면 받은 값으로 미분류 추가 저장한다")
  func saveAddsSharedValues() async throws {
    let fake = DDayStoreClientFake(folders: EditorSample.folders)
    let model = makeEditor(
      .add,
      store: fake,
      sharedContent: SharedSample.leapContent,
      folders: EditorSample.folders,
      recorder: self.recorder
    )

    await model.saveButtonTapped()?.value

    let saved = try #require(fake.dDays.first)
    #expect(fake.dDays.count == 1)
    #expect(saved.title == SharedSample.leapContent.title)
    #expect(saved.schedule == SharedSample.leapContent.schedule)
    #expect(saved.reminder == ReminderSettings.defaults(for: .dDay))
    #expect(saved.folderID == nil)
    #expect(saved.photo == nil)
    #expect(!saved.showsAge)
    #expect(self.recorder.outcomes == [.saved(saved)])
  }
}
