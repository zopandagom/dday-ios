import Core
import DDayStoreInterface
import DDayStoreTesting
import Foundation
import Testing
@testable import DDayEditorFeature

/// 나이 표시 켜기·끄기. 세는 방식·날짜와 무관하게 늘 받고, 저장값(`DDayDraft.showsAge`)에 담긴다.
@MainActor
struct DDayEditorModelAgeTests {
  let recorder = OutcomeRecorder()

  @Test("추가 모드는 나이 표시 꺼짐으로 시작하고 변경 없음이다")
  func addStartsOff() {
    let model = makeEditor(.add)

    #expect(!model.showsAge)
    #expect(!model.draft.showsAge)
    #expect(!model.hasChanges)
  }

  @Test("수정 모드는 저장된 나이 표시로 시작하고 변경 없음이다")
  func editStartsWithStoredValue() {
    let (model, _) = makeEditEditor(EditorSample.dDay(showsAge: true))

    #expect(model.showsAge)
    #expect(model.draft.showsAge)
    #expect(!model.hasChanges)
  }

  @Test("나이 표시를 바꾸면 저장값에 반영되고, 되돌리면 변경 없음이다")
  func toggleChangesDraft() {
    let (model, _) = makeEditEditor()

    model.showsAgeChanged(true)
    #expect(model.showsAge)
    #expect(model.draft.showsAge)
    #expect(model.hasChanges)

    model.showsAgeChanged(true)
    #expect(model.showsAge)

    model.showsAgeChanged(false)
    #expect(!model.showsAge)
    #expect(!model.draft.showsAge)
    #expect(!model.hasChanges)
  }

  @Test("세는 방식·날짜를 바꿔도 나이 표시는 그대로다")
  func otherInputsKeepShowsAge() {
    let (model, _) = makeEditEditor(EditorSample.dDay(showsAge: true))

    model.countingStyleChanged(.dPlus)
    model.countingStyleChanged(.dDay)
    model.repeatRuleChanged(.none)
    model.calendarKindChanged(.lunar)
    model.calendarKindChanged(.solar)
    model.solarDayChanged(EditorSample.day(1990, 5, 5))

    #expect(model.showsAge)
    #expect(model.draft.showsAge)
  }

  @Test("추가 저장은 나이 표시를 저장소에 넘긴다")
  func addSavePassesShowsAge() async throws {
    let fake = DDayStoreClientFake()
    let model = makeEditor(.add, store: fake, recorder: self.recorder)
    model.titleChanged("엄마 생일")
    model.showsAgeChanged(true)

    await model.saveButtonTapped()?.value

    let saved = try #require(fake.dDays.first)
    #expect(saved.showsAge)
    #expect(self.recorder.outcomes == [.saved(saved)])
  }

  @Test("수정 저장은 나이 표시를 저장소에 넘긴다")
  func editSavePassesShowsAge() async throws {
    let (model, fake) = makeEditEditor(EditorSample.dDay(showsAge: true), recorder: self.recorder)
    model.showsAgeChanged(false)

    await model.saveButtonTapped()?.value

    let saved = try #require(fake.dDays.first)
    #expect(!saved.showsAge)
    #expect(self.recorder.outcomes == [.saved(saved)])
  }

  @Test("저장 중·끝난 뒤에는 나이 표시 이벤트를 무시한다")
  func ignoredWhileSavingAndAfterFinish() async throws {
    let store = ControlledEditorStore()
    let model = makeEditor(.edit(EditorSample.dDay()), store: store, recorder: self.recorder)
    model.showsAgeChanged(true)
    let draft = model.draft

    let task = model.saveButtonTapped()
    #expect(model.phase == .saving)
    model.showsAgeChanged(false)
    #expect(model.showsAge)
    #expect(model.draft == draft)

    try await store.waitForPendingWrite()
    let saved = EditorSample.dDay(showsAge: true)
    try store.resumeWrite(with: .success(saved))
    await task?.value

    #expect(store.calls == [.update(EditorSample.originalID, draft)])
    #expect(model.phase == .finished)
    model.showsAgeChanged(false)
    #expect(model.showsAge)
  }
}
