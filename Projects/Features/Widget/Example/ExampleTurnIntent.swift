import AppIntents

/// 데모용 달력 머리줄 버튼 intent: 아무것도 하지 않는다 (실제 넘김은 위젯 확장 `CalendarWidgetTurnIntent`).
/// 개발용 문구라 카탈로그 밖.
struct ExampleTurnIntent: AppIntent {
  static let title: LocalizedStringResource = "Example turn"
  static let isDiscoverable = false

  func perform() async throws -> some IntentResult {
    .result()
  }
}
