import AppIntents
import SwiftUI
import WidgetFeature
import WidgetKit

/// 달력 위젯 설정: 폴더 (비우면 전체).
struct CalendarWidgetIntent: WidgetConfigurationIntent {
  static let title: LocalizedStringResource = "widget.intent.calendarWidget.title"
  static let description = IntentDescription("widget.intent.calendarWidget.description")

  @Parameter(title: "widget.intent.folder")
  var folder: WidgetFolderEntity?
}

/// 달력 위젯 (크게): 보는 달 그리드·오늘·기념일 점. 날짜 칸을 누르면 앱 달력의 그 날.
/// 머리줄 ◀·▶·제목(이번 달이 아닐 때)은 `CalendarWidgetTurnIntent` 로 달을 넘기고, 넘긴 달은 확장 자기 저장 공간에 둔다
/// (모든 달력 위젯이 함께, 넘긴 날이 지나면 이번 달).
struct DDayCalendarWidget: Widget {
  /// 위젯 kind. 버튼 intent 가 이 kind 의 타임라인을 다시 만들게 한다.
  static let kind = "DDayCalendarWidget"

  var body: some WidgetConfiguration {
    AppIntentConfiguration(
      kind: Self.kind,
      intent: CalendarWidgetIntent.self,
      provider: CalendarWidgetProvider()
    ) { entry in
      CalendarWidgetEntryView(entry: entry)
    }
    .configurationDisplayName("widget.calendarWidget.name")
    .description("widget.calendarWidget.description")
    .supportedFamilies([.systemLarge])
  }
}

/// 크기를 환경에서 읽어 WidgetFeature View 에 넘긴다.
private struct CalendarWidgetEntryView: View {
  let entry: CalendarWidgetEntry
  @Environment(\.widgetFamily) private var family

  var body: some View {
    CalendarWidgetView(entry: self.entry, family: self.family) { CalendarWidgetTurnIntent(turn: $0) }
  }
}

/// 달력 위젯 타임라인: 디데이 위젯과 같은 정책(`CalendarWidgetLoader`). 사진은 읽지 않는다.
/// 넘긴 달 기록은 타임라인을 만들 때 한 번 읽는다(갤러리 미리보기·자리 표시는 이번 달, 읽지 않음).
struct CalendarWidgetProvider: AppIntentTimelineProvider {
  func placeholder(in context: Context) -> CalendarWidgetEntry {
    CalendarWidgetLoader.placeholder(now: Date(), timeZone: .autoupdatingCurrent)
  }

  func snapshot(for configuration: CalendarWidgetIntent, in context: Context) async -> CalendarWidgetEntry {
    let now = Date()
    // 위젯 갤러리: 저장소를 읽지 않고 디데이 없는 이번 달.
    if context.isPreview {
      return CalendarWidgetLoader.placeholder(now: now, timeZone: .autoupdatingCurrent)
    }
    let result = await Self.load(configuration, now: now)
    return result.entries.first ?? CalendarWidgetLoader.placeholder(now: now, timeZone: .autoupdatingCurrent)
  }

  func timeline(for configuration: CalendarWidgetIntent, in context: Context) async -> Timeline<CalendarWidgetEntry> {
    let result = await Self.load(configuration, now: Date())
    return Timeline(entries: result.entries, policy: result.reloadAfter.map { .after($0) } ?? .atEnd)
  }

  private static func load(_ configuration: CalendarWidgetIntent, now: Date) async -> CalendarWidgetLoader.Result {
    await CalendarWidgetLoader.load(
      reader: WidgetStore.reader,
      folderID: configuration.folder?.id,
      monthRecord: WidgetStore.calendarMonthStore.calendarWidgetMonth(),
      now: now,
      timeZone: .autoupdatingCurrent
    )
  }
}
