import Core

public extension DDayEditorModel {
  // MARK: - 세는 방식 이벤트

  /// 스위치를 건드리기 전이면 연·100일 단위 켜짐을 새 방식의 기본값으로 바꾼다 (날짜는 그대로,
  /// `EditorReminderState.countingStyleChanged(to:)`). 그 밖에는 알림 값을 건드리지 않고 범주 노출만 다시 계산된다.
  /// 선택지는 `.dDay`·`.dPlus` 두 개다 (`countingChoices`). `.dPlus` 를 고르면 당일 포함 값에 따라 `.dPlus`/`.dayOne`,
  /// `.dayOne` 이 오면 지난 날 + 당일 포함으로 받는다.
  func countingStyleChanged(_ style: CountingStyle) {
    let includesStartDay = self.includesStartDay || style == .dayOne
    self.changeCounting(
      includesStartDay: includesStartDay,
      style: Self.countingStyle(choice: style, includesStartDay: includesStartDay)
    )
  }

  /// 당일을 1일로 세기 Toggle. D-day 방식은 `includesStartDay` 만, 지난 날 방식은 `.dPlus`↔`.dayOne` 도 바꾼다.
  func includesStartDayChanged(_ isOn: Bool) {
    self.changeCounting(
      includesStartDay: isOn,
      style: Self.countingStyle(choice: self.countingChoice, includesStartDay: isOn)
    )
  }

  /// 화면 선택지 + 당일 포함 → 저장할 세는 방식.
  private static func countingStyle(choice: CountingStyle, includesStartDay: Bool) -> CountingStyle {
    switch choice {
    case .dDay: .dDay
    case .dPlus, .dayOne: includesStartDay ? .dayOne : .dPlus
    }
  }
}
