import Core
import DDayStoreInterface
import DDayStoreTesting
import Foundation
import Testing
@testable import DDayEditorFeature

/// 세는 방식 선택지 [남은 날]·[지난 날] 과 그 아래 당일을 1일로 세기 Toggle (`includesStartDay`, 두 방식이 함께 쓴다).
/// D-day 방식은 `DDaySchedule.includesStartDay`, 지난 날 방식은 `.dPlus`(꺼짐)·`.dayOne`(켜짐)으로 저장한다.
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

  /// 지난 날 방식으로 저장한 디데이 (`.dPlus` 또는 `.dayOne`).
  static func sinceDDay(_ style: CountingStyle) -> DDay {
    let sample = EditorSample.dDay()
    return DDay(
      id: sample.id,
      title: sample.title,
      schedule: DDaySchedule(date: sample.schedule.date, repeatRule: .none, countingStyle: style),
      reminder: sample.reminder,
      createdAt: sample.createdAt,
      updatedAt: sample.updatedAt
    )
  }

  @Test("추가 모드는 꺼짐·D-day 로 시작하고 선택지는 [남은 날]·[지난 날] 두 개다")
  func addStartsOff() {
    let model = makeEditor(.add)

    #expect(!model.includesStartDay)
    #expect(!model.draft.schedule.includesStartDay)
    #expect(model.countingChoices == [.dDay, .dPlus])
    #expect(model.countingChoice == .dDay)
    #expect(!model.hasChanges)
  }

  @Test("수정 모드: 1일째(.dayOne) 저장값은 [지난 날] + 켜짐, D+ 는 [지난 날] + 꺼짐으로 시작한다")
  func editSinceStartsWithChoiceAndToggle() {
    let (dayOne, _) = makeEditEditor(Self.sinceDDay(.dayOne))
    #expect(dayOne.countingChoice == .dPlus)
    #expect(dayOne.countingStyle == .dayOne)
    #expect(dayOne.includesStartDay)
    #expect(!dayOne.hasChanges)

    let (dPlus, _) = makeEditEditor(Self.sinceDDay(.dPlus))
    #expect(dPlus.countingChoice == .dPlus)
    #expect(!dPlus.includesStartDay)
    #expect(!dPlus.hasChanges)
  }

  @Test("지난 날 방식에서 Toggle 을 켜면 .dayOne, 끄면 .dPlus 로 저장된다")
  func sinceToggleSwitchesStyle() {
    let (model, _) = makeEditEditor(Self.sinceDDay(.dPlus))

    model.includesStartDayChanged(true)
    #expect(model.countingStyle == .dayOne)
    #expect(model.countingChoice == .dPlus)
    #expect(model.draft.schedule.countingStyle == .dayOne)
    #expect(!model.draft.schedule.includesStartDay)
    #expect(model.hasChanges)

    model.includesStartDayChanged(false)
    #expect(model.draft.schedule.countingStyle == .dPlus)
    #expect(!model.hasChanges)
  }

  @Test("방식을 바꿔도 Toggle 값은 이어진다: D-day 켬 → [지난 날] 은 .dayOne, 1일째 → [남은 날] 은 당일 포함 D-day")
  func toggleCarriesAcrossChoices() {
    let model = makeEditor(.add)
    model.includesStartDayChanged(true)

    model.countingStyleChanged(.dPlus)
    #expect(model.countingStyle == .dayOne)
    #expect(model.includesStartDay)

    model.countingStyleChanged(.dDay)
    #expect(model.countingStyle == .dDay)
    #expect(model.draft.schedule.includesStartDay)

    let (edit, _) = makeEditEditor(Self.sinceDDay(.dayOne))
    edit.countingStyleChanged(.dDay)
    #expect(edit.draft.schedule == DDaySchedule(date: edit.date, countingStyle: .dDay, includesStartDay: true))
  }

  @Test(".dayOne 이 오면 [지난 날] + 켜짐으로 받는다")
  func dayOneEventTurnsToggleOn() {
    let model = makeEditor(.add)

    model.countingStyleChanged(.dayOne)
    #expect(model.countingStyle == .dayOne)
    #expect(model.countingChoice == .dPlus)
    #expect(model.includesStartDay)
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

  @Test("수정 원본(D-day·켬)을 [지난 날]로 바꾸면 1일째·변경 있음, D-day 로 되돌리면 변경 없음이다")
  func editRoundTripThroughDPlus() {
    let (model, _) = makeEditEditor(Self.includingDDay())

    model.countingStyleChanged(.dPlus)
    #expect(model.countingStyle == .dayOne)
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

/// 당일 포함 Toggle·footer 문구 (ko·en). D-day 방식 footer 는 반복 없음일 때만 "지난 뒤 다음 날이 D+2" 를 덧붙인다.
struct DDayEditorIncludesStartDayTextTests {
  static let korean = Locale(identifier: "ko_KR")
  static let english = Locale(identifier: "en_US")

  func text(_ resource: LocalizedStringResource, _ locale: Locale) -> String {
    DDayEditorText.localized(resource, locale: locale)
  }

  @Test("Toggle 이름: D-day 는 디데이 당일, 지난 날은 시작일")
  func toggleLabel() {
    #expect(self.text(DDayEditorText.includesStartDayToggle(.dDay), Self.korean) == "디데이 당일을 1일로 세기")
    #expect(self.text(DDayEditorText.includesStartDayToggle(.dDay), Self.english) == "Count the D-Day as Day 1")
    #expect(self.text(DDayEditorText.includesStartDayToggle(.dPlus), Self.korean) == "시작일을 1일로 세기")
    #expect(self.text(DDayEditorText.includesStartDayToggle(.dPlus), Self.english) == "Count the Start Date as Day 1")
  }

  @Test("footer: 지난 날 방식은 반복과 상관없이 N일째 안내 하나")
  func sinceFooter() {
    for rule in [RepeatRule.none, .yearly] {
      #expect(self.text(DDayEditorText.includesStartDayFooter(.dPlus, rule), Self.korean)
        == "시작일을 1일째로 세어 카드에 ‘N일째’로 보이고 100일 기념일이 하루 앞당겨져요.")
      #expect(self.text(DDayEditorText.includesStartDayFooter(.dPlus, rule), Self.english)
        == "Counts the start date itself as Day 1, so cards show “Day N” and 100-day milestones come a day earlier.")
    }
  }

  @Test("footer: D-day 반복 없음은 D+2 문장을 덧붙이고 매년 반복은 공통 문장만")
  func footer() {
    #expect(self.text(DDayEditorText.includesStartDayFooter(.dDay, .none), Self.korean)
      == "디데이 당일을 1일로 세어 100일 기념일이 하루 앞당겨져요. 지난 뒤에는 다음 날이 D+2예요.")
    #expect(self.text(DDayEditorText.includesStartDayFooter(.dDay, .yearly), Self.korean)
      == "디데이 당일을 1일로 세어 100일 기념일이 하루 앞당겨져요.")
    let english = "Counts the D-Day itself as Day 1, so 100-day milestones come a day earlier."
    #expect(self.text(DDayEditorText.includesStartDayFooter(.dDay, .none), Self.english)
      == english + " After the D-Day, the next day shows D+2.")
    #expect(self.text(DDayEditorText.includesStartDayFooter(.dDay, .yearly), Self.english) == english)
  }
}
