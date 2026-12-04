import AppPreferencesTesting
import CalendarFeature
import Core
import DDayStoreInterface
import DesignSystem
import Observation
import SwiftUI

/// App 없이 달력 화면만 띄우는 데모 앱. 시나리오(정상·빈 날·한 날에 5개·같은 날 기념일·음력 표 범위 밖)를 골라
/// 2026-12-02 로 고정한 오늘(`ExampleClock`)에서 확인한다. 항목을 누르면 개발용 자리 화면이 달력 위에 push 된다
/// (App 은 `DDayDetailView`). 아래 개발용 버튼으로 "하루 넘기기"(오늘 칸 옮김)와 편집·폴더 결과 흉내
/// (`dDaySaved`·`dDayDeleted`·`foldersChanged`)를 모델에 직접 넘긴다.
/// 목록 맨 위 "화면 모드"·"동작 줄이기"·"글자 크기" 로 라이트·다크·움직임·큰 글자를 고르고, "시작 필터" 로 App 이 넘기는 홈 필터
/// (전체·첫 폴더·미분류)를 흉내 낸다. [음력 보기]는 메모리 Fake(`AppPreferencesClientFake`)라 시나리오를 다시 열면 처음 값이다.
/// [이 날 추가]는 개발용 알림창으로 넘어온 날짜·폴더를 보인다 (App 은 편집 시트).
/// 스크린샷용 실행 인자: `-CalendarScenario <rawValue>`(그 시나리오를 바로 연다),
/// `-CalendarDynamicType <system|xxxLarge|accessibility3|accessibility5>`, `-CalendarColorScheme <system|light|dark>`,
/// `-CalendarShowsLunar YES`(음력 보기 켬으로 시작), `-CalendarFilter <all|firstFolder|unfiled>`.
/// 확인할 것: 2026-12 그리드(앞 빈 칸 2·5주), 오늘(2일) 원과 고른 날 원, 폴더 색 점(최대 3개), 고른 날 목록의 폴더 배지·
/// 종류 문구·기념일 표시 아이콘, AX5 에서 그리드가 7열을 유지하고(글자 상한) 아래 목록은 커진 글자로 줄바꿈되는지.
@main
struct CalendarFeatureExampleApp: App {
  @State private var clock = ExampleClock()
  @State private var session: ExampleSession?
  @State private var colorScheme: ExampleColorScheme
  @State private var reduceMotion = ExampleReduceMotion.system
  @State private var dynamicTypeSize: ExampleDynamicTypeSize
  @State private var startFilter: ExampleStartFilter

  init() {
    AppAppearance.apply()
    let defaults = UserDefaults.standard
    let clock = ExampleClock()
    self._clock = State(initialValue: clock)
    self._colorScheme = State(
      initialValue: defaults.string(forKey: "CalendarColorScheme")
        .flatMap(ExampleColorScheme.init(rawValue:)) ?? .system
    )
    self._dynamicTypeSize = State(
      initialValue: defaults.string(forKey: "CalendarDynamicType").flatMap(ExampleDynamicTypeSize.init(rawValue:))
        ?? .system
    )
    let startFilter = defaults.string(forKey: "CalendarFilter").flatMap(ExampleStartFilter.init(rawValue:)) ?? .all
    self._startFilter = State(initialValue: startFilter)
    let scenario = defaults.string(forKey: "CalendarScenario").flatMap(ExampleScenario.init(rawValue:))
    self._session = State(initialValue: scenario.map {
      ExampleSession(scenario: $0, clock: clock, startFilter: startFilter)
    })
  }

  var body: some Scene {
    WindowGroup {
      NavigationStack {
        List {
          ExampleColorSchemeSection(selection: self.$colorScheme)
          ExampleReduceMotionSection(selection: self.$reduceMotion)
          ExampleDynamicTypeSizeSection(selection: self.$dynamicTypeSize)
          Section("시작 필터 (홈에서 고른 칩 흉내)") {
            Picker("시작 필터", selection: self.$startFilter) {
              ForEach(ExampleStartFilter.allCases) { filter in
                Text(filter.title).tag(filter)
              }
            }
            .pickerStyle(.segmented)
          }
          Section("시나리오") {
            ForEach(ExampleScenario.allCases) { scenario in
              Button(scenario.title) {
                self.session = ExampleSession(scenario: scenario, clock: self.clock, startFilter: self.startFilter)
              }
            }
          }
        }
        .navigationTitle("Calendar 예제")
        .navigationDestination(item: self.$session) { session in
          ExampleCalendarScreen(session: session, clock: self.clock)
        }
      }
      .appTheme()
      .preferredColorScheme(self.colorScheme.colorScheme)
      .appReduceMotion(self.reduceMotion.value)
      .exampleDynamicTypeSize(self.dynamicTypeSize.value)
    }
  }
}

/// 항목을 눌러 연 디데이 (App 의 상세 세션 자리). 달력 모델의 콜백이 쓴다.
@MainActor
@Observable
final class ExampleNavigation {
  var openedDDay: DDay?
  /// [이 날 추가]로 넘어온 값 (개발용 알림창).
  var addRequest: ExampleAddRequest?
}

/// [이 날 추가] 콜백 값 (App 은 이 날짜·폴더로 편집 시트를 연다).
struct ExampleAddRequest: Hashable {
  let day: CalendarDay
  let folderName: String

  var message: String {
    "날짜: \(String(self.day.year))-\(String(self.day.month))-\(String(self.day.day))\n기본 폴더: \(self.folderName)"
  }
}

/// 달력을 열 때의 필터 (App 이 홈 필터를 넘기는 것을 흉내 낸다, 개발용 문구라 String Catalog 밖).
enum ExampleStartFilter: String, CaseIterable, Identifiable {
  case all
  case firstFolder
  case unfiled

  var id: Self { self }

  var title: String {
    switch self {
    case .all: "전체"
    case .firstFolder: "첫 폴더"
    case .unfiled: "미분류"
    }
  }

  func filter(folders: [DDayFolder]) -> CalendarFilter {
    switch self {
    case .all: .all
    case .firstFolder: folders.first.map { .folder($0.id) } ?? .all
    case .unfiled: .unfiled
    }
  }
}

/// 고른 시나리오의 달력 모델과 내비게이션. App 의 `AppFlow` 가 하는 일을 흉내 낸다.
@MainActor
final class ExampleSession: Identifiable, Hashable {
  let id = UUID()
  let scenario: ExampleScenario
  let navigation: ExampleNavigation
  let model: CalendarModel

  init(scenario: ExampleScenario, clock: ExampleClock, startFilter: ExampleStartFilter = .all) {
    let navigation = ExampleNavigation()
    let folders = scenario.folders
    self.scenario = scenario
    self.navigation = navigation
    self.model = CalendarModel(
      dDays: scenario.dDays,
      folders: folders,
      today: { clock.today() },
      onDDaySelected: { [weak navigation] dDay in
        // App 처럼 이미 열려 있으면 무시한다.
        guard let navigation, navigation.openedDDay == nil else { return }
        navigation.openedDDay = dDay
      },
      filter: startFilter.filter(folders: folders),
      preferences: AppPreferencesClientFake(
        showsLunarInCalendar: UserDefaults.standard.bool(forKey: "CalendarShowsLunar")
      ),
      onAddTapped: { [weak navigation] day, folderID in
        guard let navigation, navigation.addRequest == nil else { return }
        let name = folderID.flatMap { id in folders.first { $0.id == id } }.map { String(describing: $0.name) }
        navigation.addRequest = ExampleAddRequest(day: day, folderName: name ?? "없음")
      }
    )
  }

  nonisolated static func == (lhs: ExampleSession, rhs: ExampleSession) -> Bool {
    lhs.id == rhs.id
  }

  nonisolated func hash(into hasher: inout Hasher) {
    hasher.combine(self.id)
  }
}

/// 달력 화면 + 개발용 버튼(하루 넘기기·결과 흉내) + 항목을 눌렀을 때의 자리 화면.
struct ExampleCalendarScreen: View {
  let session: ExampleSession
  let clock: ExampleClock

  var body: some View {
    CalendarView(model: self.session.model)
      .navigationDestination(item: Binding(
        get: { self.session.navigation.openedDDay },
        set: { self.session.navigation.openedDDay = $0 }
      )) { dDay in
        ExampleDetailPlaceholder(dDay: dDay)
      }
      .alert(
        "이 날 추가 (App 은 편집 시트)",
        isPresented: Binding(
          get: { self.session.navigation.addRequest != nil },
          set: {
            if !$0 {
              self.session.navigation.addRequest = nil
            }
          }
        ),
        presenting: self.session.navigation.addRequest
      ) { _ in
        Button("확인") {}
      } message: { request in
        Text(request.message)
      }
      .safeAreaInset(edge: .bottom) {
        HStack {
          Button("하루 넘기기") {
            self.clock.advanceOneDay()
            self.session.model.calendarDayChanged()
          }
          Menu("결과 흉내") {
            Button("첫 디데이 날짜 +1일 저장 (dDaySaved)") { self.shiftFirstDDay() }
            Button("첫 디데이 삭제 (dDayDeleted)", role: .destructive) { self.deleteFirstDDay() }
            Button("첫 폴더 색 바꾸기 (foldersChanged)") { self.recolorFirstFolder() }
            Button("첫 폴더 지우기 (foldersChanged)", role: .destructive) { self.deleteFirstFolder() }
          }
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.small)
        // 개발용 버튼은 큰 글자에서 화면을 가리지 않게 글자 크기를 고정한다.
        .dynamicTypeSize(.large)
        .padding(8)
      }
  }

  private func shiftFirstDDay() {
    let model = self.session.model
    guard let dDay = model.dDays.first, case let .solar(day) = dDay.schedule.date,
          let next = day.adding(days: 1) else { return }
    model.dDaySaved(DDay(
      id: dDay.id,
      title: dDay.title,
      schedule: DDaySchedule(
        date: .solar(next),
        repeatRule: dDay.schedule.repeatRule,
        countingStyle: dDay.schedule.countingStyle,
        includesStartDay: dDay.schedule.includesStartDay
      ),
      reminder: dDay.reminder,
      createdAt: dDay.createdAt,
      updatedAt: Date(),
      folderID: dDay.folderID
    ))
  }

  private func deleteFirstDDay() {
    let model = self.session.model
    guard let dDay = model.dDays.first else { return }
    model.dDayDeleted(id: dDay.id)
  }

  private func deleteFirstFolder() {
    let model = self.session.model
    model.foldersChanged(Array(model.folders.dropFirst()))
  }

  private func recolorFirstFolder() {
    let model = self.session.model
    guard let first = model.folders.first,
          let index = FolderColor.allCases.firstIndex(of: first.color) else { return }
    let color = FolderColor.allCases[(index + 1) % FolderColor.allCases.count]
    let recolored = DDayFolder(id: first.id, name: first.name, color: color, icon: first.icon)
    model.foldersChanged([recolored] + model.folders.dropFirst())
  }
}

/// 항목을 눌렀을 때의 개발용 자리 화면 (App 은 디데이 상세).
struct ExampleDetailPlaceholder: View {
  let dDay: DDay

  var body: some View {
    List {
      LabeledContent("제목", value: self.dDay.title)
      LabeledContent("날짜", value: String(describing: self.dDay.schedule.date))
      LabeledContent("세는 방식", value: self.dDay.schedule.countingStyle.rawValue)
    }
    .navigationTitle("상세 자리")
  }
}
