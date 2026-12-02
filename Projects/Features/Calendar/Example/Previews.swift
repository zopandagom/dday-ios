import CalendarFeature
import DesignSystem
import SwiftUI

#Preview("정상 (2026-12)") {
  @Previewable @State var session = ExampleSession(scenario: .normal, clock: ExampleClock())
  NavigationStack { CalendarView(model: session.model) }
    .appTheme()
}

#Preview("빈 날") {
  @Previewable @State var session = ExampleSession(scenario: .empty, clock: ExampleClock())
  NavigationStack { CalendarView(model: session.model) }
    .appTheme()
}

#Preview("첫 폴더 필터") {
  @Previewable @State var session = ExampleSession(scenario: .normal, clock: ExampleClock(), startFilter: .firstFolder)
  NavigationStack { CalendarView(model: session.model) }
    .appTheme()
}

#Preview("한 날에 5개") {
  @Previewable @State var session = ExampleSession(scenario: .crowded, clock: ExampleClock())
  NavigationStack { CalendarView(model: session.model) }
    .appTheme()
}
