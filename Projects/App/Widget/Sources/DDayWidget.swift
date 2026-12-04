import AppIntents
import SwiftUI
import WidgetFeature
import WidgetKit

/// 디데이 위젯 설정에서 무엇을 보일지.
enum DDayWidgetMode: String, AppEnum {
  case automatic
  case specific

  static let typeDisplayRepresentation: TypeDisplayRepresentation = "widget.intent.mode.type"
  static let caseDisplayRepresentations: [DDayWidgetMode: DisplayRepresentation] = [
    .automatic: "widget.intent.mode.automatic",
    .specific: "widget.intent.mode.specific",
  ]
}

/// 디데이 위젯 설정: 가장 가까운 디데이(폴더 또는 전체에서 홈 목록 맨 위) / 직접 고르기.
struct DDayWidgetIntent: WidgetConfigurationIntent {
  static let title: LocalizedStringResource = "widget.intent.dDayWidget.title"
  static let description = IntentDescription("widget.intent.dDayWidget.description")

  @Parameter(title: "widget.intent.mode", default: .automatic)
  var mode: DDayWidgetMode

  /// nil = 전체.
  @Parameter(title: "widget.intent.folder")
  var folder: WidgetFolderEntity?

  @Parameter(title: "widget.intent.dDay")
  var dDay: WidgetDDayEntity?

  /// 키 경로에 뿌리 타입을 적는다: CI 의 Xcode 26(macos-26 러너)은 `When(\.$mode, …)` 의 뿌리를 추론하지 못해
  /// "cannot infer key path type from context" 로 빌드가 실패한다 (로컬 Xcode 27 은 추론한다).
  static var parameterSummary: some ParameterSummary {
    When(\DDayWidgetIntent.$mode, .equalTo, .specific) {
      Summary {
        \DDayWidgetIntent.$mode
        \DDayWidgetIntent.$dDay
      }
    } otherwise: {
      Summary {
        \DDayWidgetIntent.$mode
        \DDayWidgetIntent.$folder
      }
    }
  }

  /// 설정 값 → WidgetFeature 선택 (변환 규칙은 Feature).
  var selection: DDayWidgetSelection {
    DDayWidgetSelection(isSpecific: self.mode == .specific, folderID: self.folder?.id, dDayID: self.dDay?.id)
  }
}

/// 디데이 위젯 (작게·중간·잠금 화면 세 크기).
struct DDayWidget: Widget {
  var body: some WidgetConfiguration {
    AppIntentConfiguration(kind: "DDayWidget", intent: DDayWidgetIntent.self, provider: DDayWidgetProvider()) { entry in
      DDayWidgetEntryView(entry: entry)
    }
    .configurationDisplayName("widget.dDayWidget.name")
    .description("widget.dDayWidget.description")
    .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    // 사진을 위젯 끝까지 채운다. 여백은 WidgetFeature View 가 정한다.
    .contentMarginsDisabled()
  }
}

/// 크기를 환경에서 읽어 WidgetFeature View 에 넘긴다.
private struct DDayWidgetEntryView: View {
  let entry: DDayWidgetEntry
  @Environment(\.widgetFamily) private var family

  var body: some View {
    DDayWidgetView(entry: self.entry, family: self.family)
  }
}

/// 디데이 위젯 타임라인: 지금 + 다음 7번의 자정 항목(`DDayWidgetLoader`). 실패면 15분 뒤 다시.
/// 사진은 그리는 크기(작게·중간)에서만, 보이는 디데이 하나만 읽는다.
struct DDayWidgetProvider: AppIntentTimelineProvider {
  func placeholder(in context: Context) -> DDayWidgetEntry {
    DDayWidgetSample.entry(now: Date(), timeZone: .autoupdatingCurrent)
  }

  func snapshot(for configuration: DDayWidgetIntent, in context: Context) async -> DDayWidgetEntry {
    let now = Date()
    // 위젯 갤러리: 저장소를 읽지 않고 고정 샘플.
    if context.isPreview {
      return DDayWidgetSample.entry(now: now, timeZone: .autoupdatingCurrent)
    }
    let result = await Self.load(configuration, family: context.family, now: now)
    return result.entries.first ?? DDayWidgetSample.entry(now: now, timeZone: .autoupdatingCurrent)
  }

  func timeline(for configuration: DDayWidgetIntent, in context: Context) async -> Timeline<DDayWidgetEntry> {
    let result = await Self.load(configuration, family: context.family, now: Date())
    return Timeline(entries: result.entries, policy: result.reloadAfter.map { .after($0) } ?? .atEnd)
  }

  private static func load(
    _ configuration: DDayWidgetIntent,
    family: WidgetFamily,
    now: Date
  ) async -> DDayWidgetLoader.Result {
    let drawsPhoto = family == .systemSmall || family == .systemMedium
    return await DDayWidgetLoader.load(
      reader: WidgetStore.reader,
      selection: configuration.selection,
      photoPixelSize: drawsPhoto ? DDayWidgetPhotoLoader.maxPixelSize : nil,
      now: now,
      timeZone: .autoupdatingCurrent
    )
  }
}
