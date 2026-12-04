import Core
import DDayStoreInterface
import DDayStoreTesting
import Foundation
import Testing
@testable import DDayEditorFeature

/// [디데이 당일을 1일로 세기] (`includesStartDay`): D-day 방식일 때만 보이고 받는다. 다른 방식이면 숨기고
/// 사용자 값은 편집 중 남기며(돌아오면 복원), 저장값은 `DDaySchedule` 가 정규화한다 (D-day 가 아니면 false).
@MainActor
struct DDayEditorModelCountingTests {
  let recorder = OutcomeRecorder()

  /// 당일 포함을 켜 저장한 D-day (반복 없음).
  static func includingDDay(repeatRule: RepeatRule = .none) -> DDay {
    let sample = EditorSample.dDay(repeatRule: repeatRule)
    return DDay(
      id: sample.id,
      title: sample.title,
      schedule: DDaySchedule(date: sample.schedule.date, repeatRule: repeatRule, includesStartDay: true),
      reminder: sample.reminder,
      createdAt: sample.createdAt,
      updatedAt: sample.updatedAt
    )
  }

  @Test("추가 모드는 꺼짐으로 시작하고 D-day 기본이라 Toggle 이 보인다")
  func addStartsOff() {
    let model = makeEditor(.add)

    #expect(!model.includesStartDay)
    #expect(!model.draft.schedule.includesStartDay)
    #expect(model.showsIncludesStartDayToggle)
    #expect(!model.hasChanges)
  }

  @Test("수정 모드는 저장값(켜짐)으로 시작하고 변경 없음이다", arguments: [RepeatRule.none, .yearly])
  func editStartsWithStoredValue(rule: RepeatRule) {
    let (model, _) = makeEditEditor(Self.includingDDay(repeatRule: rule))

    #expect(model.includesStartDay)
    #expect(model.draft.schedule.includesStartDay)
    #expect(!model.hasChanges)
  }

  @Test("받은 링크의 당일 포함(켜짐)으로 시작하고 변경 없음이다")
  func sharedLinkStartsWithFlag() {
    let content = DDayShareContent(
      title: "사귄 날",
      schedule: DDaySchedule(date: .solar(EditorSample.day(2026, 3, 1)), includesStartDay: true)
    )
    let model = makeEditor(.add, sharedContent: content)

    #expect(model.includesStartDay)
    #expect(model.draft.schedule.includesStartDay)
    #expect(model.draft.schedule == content.schedule)
    #expect(!model.hasChanges)
  }

  @Test("켜면 저장값에 반영되고 변경 있음, 끄면 다시 변경 없음이다")
  func toggleChangesDraft() {
    let (model, _) = makeEditEditor()

    model.includesStartDayChanged(true)
    #expect(model.includesStartDay)
    #expect(model.draft.schedule.includesStartDay)
    #expect(model.hasChanges)

    model.includesStartDayChanged(false)
    #expect(!model.includesStartDay)
    #expect(!model.draft.schedule.includesStartDay)
    #expect(!model.hasChanges)
  }

  @Test(
    "D+·1일째로 바꾸면 Toggle 이 숨고 저장값은 꺼짐, 그동안 이벤트는 무시, D-day 로 돌아오면 원값 복원",
    arguments: [CountingStyle.dPlus, .dayOne]
  )
  func otherStyleHidesAndKeepsValue(style: CountingStyle) {
    let model = makeEditor(.add)
    model.includesStartDayChanged(true)

    model.countingStyleChanged(style)
    #expect(!model.showsIncludesStartDayToggle)
    #expect(model.includesStartDay)
    #expect(!model.draft.schedule.includesStartDay)

    model.includesStartDayChanged(false)
    #expect(model.includesStartDay)

    model.countingStyleChanged(.dDay)
    #expect(model.showsIncludesStartDayToggle)
    #expect(model.includesStartDay)
    #expect(model.draft.schedule.includesStartDay)
  }

  @Test("수정 원본(D-day·켬)을 D+ 로 바꾸면 변경 있음, D-day 로 되돌리면 변경 없음이다")
  func editRoundTripThroughDPlus() {
    let (model, _) = makeEditEditor(Self.includingDDay())

    model.countingStyleChanged(.dPlus)
    #expect(model.hasChanges)

    model.countingStyleChanged(.dDay)
    #expect(!model.hasChanges)
  }

  @Test("저장 중·끝난 뒤에는 당일 포함 이벤트를 무시한다")
  func ignoredWhileSavingAndAfterFinish() async throws {
    let store = ControlledEditorStore()
    let model = makeEditor(.edit(EditorSample.dDay()), store: store, recorder: self.recorder)
    model.includesStartDayChanged(true)
    let draft = model.draft

    let task = model.saveButtonTapped()
    #expect(model.phase == .saving)
    model.includesStartDayChanged(false)
    #expect(model.includesStartDay)
    #expect(model.draft == draft)

    try await store.waitForPendingWrite()
    try store.resumeWrite(with: .success(Self.includingDDay(repeatRule: .yearly)))
    await task?.value

    #expect(store.calls == [.update(EditorSample.originalID, draft)])
    #expect(model.phase == .finished)
    model.includesStartDayChanged(false)
    #expect(model.includesStartDay)
  }

  @Test("추가 저장은 당일 포함을 저장소에 넘긴다")
  func addSavePassesFlag() async throws {
    let fake = DDayStoreClientFake()
    let model = makeEditor(.add, store: fake, recorder: self.recorder)
    model.titleChanged("사귄 날")
    model.includesStartDayChanged(true)

    await model.saveButtonTapped()?.value

    let saved = try #require(fake.dDays.first)
    #expect(saved.schedule.includesStartDay)
    #expect(self.recorder.outcomes == [.saved(saved)])
  }

  @Test("수정 저장은 당일 포함을 저장소에 넘긴다")
  func editSavePassesFlag() async throws {
    let (model, fake) = makeEditEditor(recorder: self.recorder)
    model.includesStartDayChanged(true)

    await model.saveButtonTapped()?.value

    let saved = try #require(fake.dDays.first)
    #expect(saved.schedule.includesStartDay)
    #expect(self.recorder.outcomes == [.saved(saved)])
  }
}

/// 당일 포함 Toggle·footer 문구 (ko·en). footer 는 반복 없음일 때만 "지난 뒤 다음 날이 D+2" 를 덧붙인다.
struct DDayEditorIncludesStartDayTextTests {
  static let korean = Locale(identifier: "ko_KR")
  static let english = Locale(identifier: "en_US")

  func text(_ resource: LocalizedStringResource, _ locale: Locale) -> String {
    DDayEditorText.localized(resource, locale: locale)
  }

  @Test("Toggle 이름")
  func toggleLabel() {
    #expect(self.text(DDayEditorText.includesStartDayToggle, Self.korean) == "디데이 당일을 1일로 세기")
    #expect(self.text(DDayEditorText.includesStartDayToggle, Self.english) == "Count the D-Day as Day 1")
  }

  @Test("footer: 반복 없음은 D+2 문장을 덧붙이고 매년 반복은 공통 문장만")
  func footer() {
    #expect(self.text(DDayEditorText.includesStartDayFooter(.none), Self.korean)
      == "디데이 당일을 1일로 세어 100일 기념일이 하루 앞당겨져요. 지난 뒤에는 다음 날이 D+2예요.")
    #expect(self.text(DDayEditorText.includesStartDayFooter(.yearly), Self.korean)
      == "디데이 당일을 1일로 세어 100일 기념일이 하루 앞당겨져요.")
    let english = "Counts the D-Day itself as Day 1, so 100-day milestones come a day earlier."
    #expect(self.text(DDayEditorText.includesStartDayFooter(.none), Self.english)
      == english + " After the D-Day, the next day shows D+2.")
    #expect(self.text(DDayEditorText.includesStartDayFooter(.yearly), Self.english) == english)
  }
}
