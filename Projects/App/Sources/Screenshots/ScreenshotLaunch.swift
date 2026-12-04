#if DEBUG
  import AppPreferencesImpl
  import Core
  import DDayStoreImpl
  import PhotoInterface

  /// 촬영 모드에서 App 이 일반 실행 대신 쓰는 Client 와 장면 진행. 실행 인자 `-DDayScreenshot` 이 없으면 만들지 않는다(nil).
  ///
  /// - 저장소: 메모리 저장소(`DDayStoreClientImpl.inMemoryForScreenshots()`). 기기 디스크의 `DDay.store` 를 열지 않는다.
  /// - 설정: 촬영 전용 UserDefaults suite. 매번 첫 실행 안내를 끝낸 것으로, 달력 음력 보기는 끈 것으로 쓴다
  ///   (앞 실행이 남긴 값과 무관하게 같은 시작). `.standard` 는 건드리지 않는다. suite 이름은 번들 id 와 달라야 한다
  ///   (같으면 `UserDefaults(suiteName:)` 가 nil 이라 `.standard` 로 떨어진다, `AppPreferencesClientImpl`).
  /// - 오늘: 고정 날짜(`ScreenshotScenario.today`).
  @MainActor
  struct ScreenshotLaunch {
    static let preferencesSuiteName = "com.zopandagom.dday.screenshots"

    let store: DDayStoreClientImpl
    let preferences: AppPreferencesClientImpl
    let today: @MainActor () -> CalendarDay
    let driver: ScreenshotDriver

    init?(photoClient: any PhotoClient) {
      guard let scenario = ScreenshotScenario.current() else { return nil }
      self.store = DDayStoreClientImpl.inMemoryForScreenshots()
      self.preferences = AppPreferencesClientImpl(suiteName: Self.preferencesSuiteName)
      self.preferences.markOnboardingCompleted()
      self.preferences.setShowsLunarInCalendar(false)
      self.today = { ScreenshotScenario.today }
      self.driver = ScreenshotDriver(
        scenario: scenario,
        store: self.store,
        reader: self.store,
        photoClient: photoClient
      )
    }
  }
#endif
