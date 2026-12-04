import Core
import DesignSystem
import SwiftUI
import WidgetFeature
import WidgetKit

/// App·위젯 확장 없이 위젯 화면만 띄우는 데모 앱. 시나리오를 고르면 Fake 저장소로 실제 로더(`DDayWidgetLoader`·
/// `CalendarWidgetLoader`)를 돌려 첫 항목을 크기별로 그린다: 디데이는 작게·중간(사진 크기로 읽음)과 잠금 화면 원형·직사각형·
/// 인라인(사진 없이 읽음), 달력은 크게. 오늘은 2026-12-04 정오 고정(달력 4·6주 시나리오는 그 달).
/// 달력 시나리오: 4·5·6주 달, 점 3개 넘는 날, 넘긴 달(2027-01, 제목 옆 오늘 아이콘·오늘 원 없음), 범위 끝(9999-12, ▶ 자리 빈 칸),
/// 열 수 없음. 머리줄 버튼은 `ExampleTurnIntent`(아무것도 안 함)라 눌러도 바뀌지 않는다(넘김 규칙은 테스트, 실제 넘김은 확장).
/// 위젯 크기는 iPhone 17 Pro Max 기준 근사값(작게 170, 중간 364×170, 크게 364×382, 원형 76, 직사각형 172×76)이다.
/// 앱 안에서는 `containerBackground(for: .widget)` 가 그려지지 않으므로 칸 뒤에 같은 바탕을 흉내 내 깐다(실제 바탕 확인은 실기기).
/// 잠금 화면 크기는 어두운 바탕 + `.vibrant` 렌더링으로, "틴트 흉내"는 `.accented` 렌더링(색 입히기는 시스템이 하므로 배치만)으로 그린다.
/// 스크린샷용 실행 인자: `-WidgetScenario <rawValue>`(디데이), `-WidgetCalendarScenario <rawValue>`(달력),
/// `-WidgetColorScheme <system|light|dark>`, `-WidgetAccented YES`. 언어는 `-AppleLanguages (ko)`.
@main
struct WidgetFeatureExampleApp: App {
  @State private var colorScheme: ExampleColorScheme
  @State private var isAccented: Bool
  @State private var scenario: ExampleScenario?
  @State private var calendarScenario: ExampleCalendarScenario?

  init() {
    AppAppearance.apply()
    let defaults = UserDefaults.standard
    self._colorScheme = State(
      initialValue: defaults.string(forKey: "WidgetColorScheme").flatMap(ExampleColorScheme.init(rawValue:)) ?? .system
    )
    self._isAccented = State(initialValue: defaults.bool(forKey: "WidgetAccented"))
    self
      ._scenario = State(initialValue: defaults.string(forKey: "WidgetScenario")
        .flatMap(ExampleScenario.init(rawValue:)))
    self._calendarScenario = State(
      initialValue: defaults.string(forKey: "WidgetCalendarScenario").flatMap(ExampleCalendarScenario.init(rawValue:))
    )
  }

  var body: some Scene {
    WindowGroup {
      NavigationStack {
        List {
          ExampleColorSchemeSection(selection: self.$colorScheme)
          Section("렌더링") {
            Toggle("틴트·투명 흉내 (.accented)", isOn: self.$isAccented)
          }
          Section("디데이 위젯") {
            ForEach(ExampleScenario.allCases) { scenario in
              Button(scenario.title) { self.scenario = scenario }
            }
          }
          Section("달력 위젯") {
            ForEach(ExampleCalendarScenario.allCases) { scenario in
              Button(scenario.title) { self.calendarScenario = scenario }
            }
          }
        }
        .navigationTitle("Widget 예제")
        .navigationDestination(item: self.$scenario) { scenario in
          ExampleDDayGallery(scenario: scenario, isAccented: self.isAccented)
        }
        .navigationDestination(item: self.$calendarScenario) { scenario in
          ExampleCalendarGallery(scenario: scenario, isAccented: self.isAccented)
        }
      }
      .appTheme()
      .preferredColorScheme(self.colorScheme.colorScheme)
    }
  }
}

/// 디데이 위젯 한 시나리오를 다섯 크기로.
struct ExampleDDayGallery: View {
  let scenario: ExampleScenario
  let isAccented: Bool
  @State private var systemEntry: DDayWidgetEntry?
  @State private var accessoryEntry: DDayWidgetEntry?

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 12) {
        if let entry = self.systemEntry {
          ExampleWidgetFrame(
            title: "작게",
            size: CGSize(width: 170, height: 170),
            background: self.background(entry, .systemSmall),
            isAccented: self.isAccented
          ) {
            DDayWidgetView(entry: entry, family: .systemSmall)
          }
          ExampleWidgetFrame(
            title: "중간",
            size: CGSize(width: 364, height: 170),
            background: self.background(entry, .systemMedium),
            isAccented: self.isAccented
          ) {
            DDayWidgetView(entry: entry, family: .systemMedium)
          }
        }
        if let entry = self.accessoryEntry {
          ExampleLockScreen {
            HStack(spacing: 12) {
              DDayWidgetView(entry: entry, family: .accessoryCircular)
                .frame(width: 76, height: 76)
              DDayWidgetView(entry: entry, family: .accessoryRectangular)
                .frame(width: 172, height: 76)
            }
            DDayWidgetView(entry: entry, family: .accessoryInline)
              .frame(width: 250, height: 24, alignment: .leading)
          }
        }
      }
      .padding(16)
    }
    .navigationTitle(self.scenario.title)
    .task {
      let reader = self.scenario.reader()
      self.systemEntry = await DDayWidgetLoader.load(
        reader: reader,
        selection: self.scenario.selection,
        photoPixelSize: DDayWidgetPhotoLoader.maxPixelSize,
        now: ExampleClock.now,
        timeZone: .current
      ).entries.first
      self.accessoryEntry = await DDayWidgetLoader.load(
        reader: reader,
        selection: self.scenario.selection,
        photoPixelSize: nil,
        now: ExampleClock.now,
        timeZone: .current
      ).entries.first
    }
  }

  /// `DDayWidgetView` 의 `containerBackground` 와 같은 바탕 (앱 안에서는 그려지지 않아 흉내 낸다).
  private func background(_ entry: DDayWidgetEntry, _ family: WidgetFamily) -> Color {
    if family == .systemSmall, case let .dDay(item) = entry.content, item.photo == nil, let folder = item.folder {
      return folder.color.color
    }
    return AppColor.card
  }
}

/// 달력 위젯 한 시나리오.
struct ExampleCalendarGallery: View {
  let scenario: ExampleCalendarScenario
  let isAccented: Bool
  @State private var entry: CalendarWidgetEntry?

  var body: some View {
    ScrollView {
      if let entry = self.entry {
        ExampleWidgetFrame(
          title: "크게",
          size: CGSize(width: 364, height: 382),
          background: AppColor.card,
          isAccented: self.isAccented
        ) {
          CalendarWidgetView(entry: entry, family: .systemLarge, turnIntent: { _ in ExampleTurnIntent() })
        }
        .padding(16)
      }
    }
    .navigationTitle(self.scenario.title)
    .task {
      self.entry = await CalendarWidgetLoader.load(
        reader: self.scenario.reader(),
        folderID: nil,
        monthRecord: self.scenario.monthRecord,
        now: self.scenario.now,
        timeZone: .current
      ).entries.first
    }
  }
}

/// 홈 화면 위젯 칸 흉내: 둥근 모서리 칸 + 바탕(틴트 흉내면 시스템이 지우는 바탕 대신 회색 유리).
struct ExampleWidgetFrame<Content: View>: View {
  let title: String
  let size: CGSize
  let background: Color
  let isAccented: Bool
  @ViewBuilder let content: () -> Content

  var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      Text(self.title)
        .font(.caption)
        .foregroundStyle(.secondary)
      self.content()
        .frame(width: self.size.width, height: self.size.height)
        .background(self.isAccented ? Color.gray.opacity(0.35) : self.background)
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .environment(\.widgetRenderingMode, self.isAccented ? .accented : .fullColor)
    }
  }
}

/// 잠금 화면 흉내: 어두운 바탕 + `.vibrant` 렌더링.
struct ExampleLockScreen<Content: View>: View {
  @ViewBuilder let content: () -> Content

  var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      Text("잠금 화면 (원형·직사각형·인라인)")
        .font(.caption)
        .foregroundStyle(.secondary)
      VStack(alignment: .leading, spacing: 12) {
        self.content()
      }
      .padding(16)
      .frame(maxWidth: .infinity, alignment: .leading)
      .background(LinearGradient(colors: [.indigo, .purple], startPoint: .top, endPoint: .bottom))
      .clipShape(RoundedRectangle(cornerRadius: 22))
      .foregroundStyle(.white)
      .environment(\.colorScheme, .dark)
      .environment(\.widgetRenderingMode, .vibrant)
    }
  }
}

/// Example 의 화면 모드 (개발용 문구라 String Catalog 밖).
enum ExampleColorScheme: String, CaseIterable, Identifiable {
  case system
  case light
  case dark

  var id: Self { self }

  var title: String {
    switch self {
    case .system: "시스템"
    case .light: "라이트"
    case .dark: "다크"
    }
  }

  var colorScheme: ColorScheme? {
    switch self {
    case .system: nil
    case .light: .light
    case .dark: .dark
    }
  }
}

/// 화면 모드 고르기 섹션.
struct ExampleColorSchemeSection: View {
  @Binding var selection: ExampleColorScheme

  var body: some View {
    Section("화면 모드") {
      Picker("화면 모드", selection: self.$selection) {
        ForEach(ExampleColorScheme.allCases) { scheme in
          Text(scheme.title).tag(scheme)
        }
      }
      .pickerStyle(.segmented)
    }
  }
}
