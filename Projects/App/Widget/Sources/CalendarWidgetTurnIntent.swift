import AppIntents
import Core
import Foundation
import WidgetFeature
import WidgetKit

/// 달력 위젯 머리줄 버튼의 종류 (intent 매개변수). 단축어에 보이지 않지만 AppEnum 이 표시 문구를 요구한다.
enum CalendarWidgetTurnOption: String, AppEnum {
  case previous
  case next
  case thisMonth

  static let typeDisplayRepresentation: TypeDisplayRepresentation = "widget.intent.calendarTurn.type"
  static let caseDisplayRepresentations: [CalendarWidgetTurnOption: DisplayRepresentation] = [
    .previous: "widget.intent.calendarTurn.previous",
    .next: "widget.intent.calendarTurn.next",
    .thisMonth: "widget.intent.calendarTurn.thisMonth",
  ]

  init(_ turn: CalendarWidgetTurn) {
    switch turn {
    case .previous: self = .previous
    case .next: self = .next
    case .thisMonth: self = .thisMonth
    }
  }

  var turn: CalendarWidgetTurn {
    switch self {
    case .previous: .previous
    case .next: .next
    case .thisMonth: .thisMonth
    }
  }
}

/// 달력 위젯 머리줄 버튼(◀·▶·이번 달이 아닌 제목): 보는 달을 넘긴다 (docs/PRODUCT.md §2 "위젯").
/// 넘긴 달은 위젯 확장 자기 저장 공간(`WidgetStore.calendarMonthStore`)에 남기고, 규칙은 WidgetFeature `CalendarWidgetPaging`.
/// 다른 앱·단축어에는 보이지 않는다(`isDiscoverable = false`). 바뀌는 것은 위젯이 보는 달뿐이다.
/// perform 은 MainActor 에서 await 없이 읽기 → 계산 → 쓰기라 연속 탭도 하나씩 쌓인다. 끝에 시스템의 다시 그림과 별개로
/// 달력 위젯 타임라인을 늘 다시 만들게 한다.
struct CalendarWidgetTurnIntent: AppIntent {
  static let title: LocalizedStringResource = "widget.intent.calendarTurn.title"
  static let isDiscoverable = false

  @Parameter(title: "widget.intent.calendarTurn.turn", default: .thisMonth)
  var turn: CalendarWidgetTurnOption

  init() {}

  init(turn: CalendarWidgetTurn) {
    self.turn = CalendarWidgetTurnOption(turn)
  }

  @MainActor
  func perform() async throws -> some IntentResult {
    CalendarWidgetPaging.apply(
      self.turn.turn,
      store: WidgetStore.calendarMonthStore,
      today: CalendarDay(Date(), in: .autoupdatingCurrent)
    )
    WidgetCenter.shared.reloadTimelines(ofKind: DDayCalendarWidget.kind)
    return .result()
  }
}
