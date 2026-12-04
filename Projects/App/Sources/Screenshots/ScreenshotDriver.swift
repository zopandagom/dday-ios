#if DEBUG
  import Core
  import DDayStoreInterface
  import Foundation
  import HomeFeature
  import Observation
  import PhotoInterface
  import WidgetFeature

  /// 촬영 모드의 장면 진행: 메모리 저장소에 샘플을 채우고, 기존 흐름 메서드(카드 탭·[기념일]·[달력으로 보기]·편집 열기)로
  /// 장면을 연 뒤(위젯 장면은 위젯 로더로 항목을 읽어 `widgetBoard` 에 둔 뒤) 준비 표시 파일(`tmp/dday-screenshot-state`)에 `ready` 또는 `failed <단계>`
  /// 를 쓴다.
  /// 촬영 스크립트(`Tools/Screenshots/capture.sh`)가 이 파일을 기다렸다가 찍는다. App 이 `@State` 로 소유한다.
  ///
  /// - `idle` → `seeding` → `seeded` → `driving` → `finished` / `failed(단계)`. `start` 는 `idle` 에서 한 번만 돈다
  ///   (`.task` 가 다시 불려도 무시).
  /// - 채우기를 루트 화면보다 먼저 한다: 홈은 `onAppear` 에서 한 번만 불러오므로 먼저 그려지면 빈 목록으로 굳는다
  ///   (`ScreenshotHost` 가 `isSeeded` 전에는 루트를 그리지 않는다).
  /// - AppFlow 상태를 직접 바꾸지 않는다. 모든 열기는 흐름의 가드를 그대로 거친다.
  /// - 사진을 못 만들면 사진 없이 넘어가지 않고 실패한다 (덜 예쁜 세트를 조용히 만들지 않게).
  /// - 취소(`Task.sleep` 이 던짐)면 표시 파일 없이 끝난다 (스크립트가 시간 초과로 멈춘다).
  /// - 로그는 남기지 않는다 (PRODUCT §1, 샘플이라도 습관 유지).
  @MainActor
  @Observable
  final class ScreenshotDriver {
    enum Phase: Equatable {
      case idle
      case seeding
      case seeded
      case driving
      case finished
      case failed(String)
    }

    private(set) var phase: Phase = .idle
    /// 샘플을 다 채웠다 (루트 화면을 그려도 된다). 한 번 true 면 바뀌지 않는다.
    private(set) var isSeeded = false
    /// 위젯 장면의 항목. 있으면 호스트가 앱 루트 대신 `ScreenshotWidgetBoard` 를 그린다.
    private(set) var widgetBoard: ScreenshotWidgetBoardContent?

    @ObservationIgnored private let scenario: ScreenshotScenario
    @ObservationIgnored private let store: any DDayStoreClient
    @ObservationIgnored private let photoClient: any PhotoClient
    /// 위젯 장면이 위젯 확장과 같은 로더로 읽는 입구 (같은 메모리 저장소).
    @ObservationIgnored private let reader: any DDayStoreReader

    /// 기다리기 간격과 단계마다 최대 시간.
    private static let pollInterval = Duration.milliseconds(50)
    private static let stepTimeout = Duration.seconds(10)
    /// 상세 push 애니메이션이 끝나기를 기다리는 시간 (중첩 `navigationDestination` 이 그 뒤에야 받는다).
    private static let pushSettleDelay = Duration.milliseconds(800)
    private static let markerURL = FileManager.default.temporaryDirectory.appending(path: "dday-screenshot-state")

    init(
      scenario: ScreenshotScenario,
      store: any DDayStoreClient,
      reader: any DDayStoreReader,
      photoClient: any PhotoClient
    ) {
      self.scenario = scenario
      self.store = store
      self.reader = reader
      self.photoClient = photoClient
    }

    /// 호스트 View 의 `.task` 에서 부른다.
    func start(flow: AppFlow) async {
      guard self.phase == .idle else { return }
      try? FileManager.default.removeItem(at: Self.markerURL)
      do throws(ScreenshotStop) {
        guard let scene = self.scenario.scene else { throw .failed("unknown-scene") }
        self.phase = .seeding
        let seeded = try await self.seed()
        self.phase = .seeded
        self.isSeeded = true
        try await self.waitUntil("home") { () throws(ScreenshotStop) -> Bool in
          switch flow.homeModel.content {
          case .loaded: return true
          case .loadFailed: throw .failed("home-load")
          case .loading: return false
          }
        }
        self.phase = .driving
        try await self.drive(scene, seeded: seeded, flow: flow)
        self.phase = .finished
        Self.writeMarker("ready")
      } catch {
        switch error {
        case let .failed(stage):
          self.phase = .failed(stage)
          Self.writeMarker("failed \(stage)")
        case .cancelled:
          return
        }
      }
    }

    // MARK: - Private

    /// 사진·폴더·디데이를 채우고 대표 디데이와 위젯 칸의 디데이를 돌려준다.
    private func seed() async throws(ScreenshotStop) -> ScreenshotSeeded {
      let samples = ScreenshotSamples.dDays(isKorean: self.scenario.isKorean)
      let photos = try await self.renderPhotos(samples)
      do {
        // 첫 호출이 기본 폴더 5개를 만든다.
        let travel = try await self.store.addFolder(ScreenshotSamples.travelFolder(isKorean: self.scenario.isKorean))
        let folders = try await self.store.fetchFolders()
        var featured: DDay?
        var widgetDDays: [ScreenshotWidgetSlot: DDay] = [:]
        for (index, sample) in samples.enumerated() {
          let folderID: UUID? = switch sample.folder {
          case let .system(defaultFolder): folders.first { $0.name == .system(defaultFolder) }?.id
          case .travel: travel.id
          }
          guard let folderID else { throw ScreenshotStop.failed("seed") }
          let dDay = try await self.store.add(DDayDraft(
            title: sample.title,
            schedule: sample.schedule,
            reminder: ReminderSettings.defaults(for: sample.schedule.countingStyle),
            photo: photos[index].map(DDayPhotoChange.replace) ?? .keep,
            folderID: folderID,
            showsAge: sample.showsAge
          ))
          if sample.isFeatured {
            featured = dDay
          }
          if let slot = sample.widgetSlot {
            widgetDDays[slot] = dDay
          }
        }
        guard let featured, widgetDDays.count == ScreenshotWidgetSlot.allCases.count else {
          throw ScreenshotStop.failed("seed")
        }
        return ScreenshotSeeded(featured: featured, widgetDDays: widgetDDays)
      } catch {
        throw .failed("seed")
      }
    }

    /// 샘플 순번마다 사진 (사진 없는 샘플은 빠진다). 하나라도 못 만들면 `failed("photo")`.
    private func renderPhotos(_ samples: [ScreenshotSample]) async throws(ScreenshotStop) -> [Int: CardPhoto] {
      var photos: [Int: CardPhoto] = [:]
      for (index, sample) in samples.enumerated() {
        guard let spec = sample.photo else { continue }
        guard let photo = await ScreenshotPhotoRenderer.cardPhoto(spec, photoClient: self.photoClient) else {
          throw .failed("photo")
        }
        photos[index] = photo
      }
      return photos
    }

    private func drive(_ scene: ScreenshotScene, seeded: ScreenshotSeeded, flow: AppFlow) async throws(ScreenshotStop) {
      let featured = seeded.featured
      switch scene {
      case .home:
        return
      case .detail:
        try await self.openDetail(featured, flow: flow)
      case .timeline:
        try await self.openDetail(featured, flow: flow)
        try await self.sleep(Self.pushSettleDelay)
        flow.detail?.model.timelineRowTapped()
        try await self.waitUntil("timeline") { flow.presentedTimeline != nil }
      case .calendar:
        flow.homeModel.calendarButtonTapped()
        try await self.waitUntil("calendar") { flow.calendar != nil }
      case .editor:
        // 상세의 [편집]이 부르는 것과 같은 메서드. 홈 위에 수정 시트를 띄운다.
        flow.openEditor(.edit(featured))
        try await self.waitUntil("editor") { flow.editor != nil }
      case .widget:
        self.widgetBoard = try await self.loadWidgetBoard(seeded.widgetDDays)
      }
    }

    /// 위젯 확장과 같은 로더(`DDayWidgetLoader`·`CalendarWidgetLoader`)로 고정 오늘의 첫 항목을 읽는다.
    /// 디데이 칸은 그 디데이를 직접 고른 설정(사진 크기로 읽음), 달력은 전체 폴더·이번 달이다.
    /// 사진 없이 오거나(작게·중간) 디데이·달력이 아닌 항목이면 실패한다 (덜 예쁜 세트를 조용히 만들지 않게).
    private func loadWidgetBoard(
      _ dDays: [ScreenshotWidgetSlot: DDay]
    ) async throws(ScreenshotStop) -> ScreenshotWidgetBoardContent {
      let now = ScreenshotScenario.todayNoon
      var entries: [ScreenshotWidgetSlot: DDayWidgetEntry] = [:]
      for slot in ScreenshotWidgetSlot.allCases {
        guard let dDay = dDays[slot] else { throw .failed("widget-seed") }
        let entry = await DDayWidgetLoader.load(
          reader: self.reader,
          selection: .specific(dDay.id),
          photoPixelSize: DDayWidgetPhotoLoader.maxPixelSize,
          now: now,
          timeZone: .current
        ).entries.first
        guard let entry, case let .dDay(item) = entry.content, item.photo != nil else {
          throw .failed("widget-dday")
        }
        entries[slot] = entry
      }
      let calendar = await CalendarWidgetLoader.load(
        reader: self.reader,
        folderID: nil,
        monthRecord: nil,
        now: now,
        timeZone: .current
      ).entries.first
      guard let calendar, case .calendar = calendar.state else { throw .failed("widget-calendar") }
      return ScreenshotWidgetBoardContent(dDays: entries, calendar: calendar)
    }

    /// 카드 탭과 같은 경로로 상세를 열고 압축본(큰 사진)을 읽을 때까지 기다린다 (읽었으면 화면이 나타났다).
    private func openDetail(_ dDay: DDay, flow: AppFlow) async throws(ScreenshotStop) {
      flow.homeModel.dDayTapped(id: dDay.id)
      try await self.waitUntil("detail") { () throws(ScreenshotStop) -> Bool in
        guard let largePhoto = flow.detail?.model.largePhoto else { return false }
        switch largePhoto {
        case .loaded: return true
        case .notLoaded, .loading: return false
        default: throw .failed("detail-photo")
        }
      }
    }

    /// 조건이 참이 될 때까지 기다린다. 시간을 넘기면 `failed("<단계>-timeout")`.
    private func waitUntil(
      _ stage: String,
      _ condition: () throws(ScreenshotStop) -> Bool
    ) async throws(ScreenshotStop) {
      let clock = ContinuousClock()
      let deadline = clock.now + Self.stepTimeout
      while try !condition() {
        guard clock.now < deadline else { throw .failed("\(stage)-timeout") }
        try await self.sleep(Self.pollInterval)
      }
    }

    private func sleep(_ duration: Duration) async throws(ScreenshotStop) {
      do {
        try await Task.sleep(for: duration)
      } catch {
        throw .cancelled
      }
    }

    /// 한 번에 바꿔 쓴다 (스크립트의 0.2초 폴링이 반쯤 쓴 내용을 읽지 않게). 쓰기 실패는 무시한다(스크립트가 시간 초과로 멈춘다).
    private static func writeMarker(_ text: String) {
      try? Data("\(text)\n".utf8).write(to: self.markerURL, options: .atomic)
    }
  }

  /// 채운 샘플 중 장면이 쓰는 디데이.
  struct ScreenshotSeeded {
    /// 상세·기념일 목록·편집 장면의 대표.
    let featured: DDay
    /// 위젯 장면의 칸마다 디데이 (모든 칸이 있다).
    let widgetDDays: [ScreenshotWidgetSlot: DDay]
  }

  /// 장면 진행을 멈춘 이유.
  enum ScreenshotStop: Error {
    /// 표시 파일에 `failed <단계>` 를 쓴다.
    case failed(String)
    /// 취소. 표시 파일을 쓰지 않는다.
    case cancelled
  }
#endif
