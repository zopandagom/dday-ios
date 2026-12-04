#if DEBUG
  import Core
  import Foundation

  /// App Store 스크린샷 촬영 모드의 장면 (DEBUG 빌드에만 있다). 실행 인자 `-DDayScreenshot <장면>` 의 값이다.
  /// 촬영 스크립트 `Tools/Screenshots/capture.sh` 가 이 값들로 앱을 띄운다 (값을 바꾸면 스크립트의 장면 표도 바꾼다).
  enum ScreenshotScene: String {
    case home
    case detail
    case timeline
    case calendar
    case editor
    /// 홈 화면 흉내 바탕 위의 위젯(작게 둘·중간·달력 크게). 앱 화면이 아니라 `ScreenshotWidgetBoard` 를 그린다.
    case widget
  }

  /// 촬영 모드 실행 정보. 인자 키가 없으면 일반 실행(nil)이다.
  struct ScreenshotScenario {
    /// 실행 인자 키. 이 키가 **있기만 하면** 값과 무관하게 촬영 모드(메모리 저장소)다: 값 오타로 실제 저장소를 열지 않게.
    static let argumentKey = "-DDayScreenshot"
    /// 촬영 모드의 고정 오늘. 다시 찍어도 카운트·달력 달·기념일이 같게 한다 (샘플 날짜는 이 날 기준, `ScreenshotSamples`).
    static let today = CalendarDay(year: 2026, month: 12, day: 12) ?? CalendarDay(Date(), in: .autoupdatingCurrent)
    /// 고정 오늘의 정오 (기기 시간대). 위젯 로더처럼 `Date` 를 받는 곳에 넘긴다 (정오라 시간대가 바뀌어도 같은 날).
    static var todayNoon: Date {
      var calendar = Calendar(identifier: .gregorian)
      calendar.timeZone = .current
      let components = DateComponents(year: self.today.year, month: self.today.month, day: self.today.day, hour: 12)
      return calendar.date(from: components) ?? Date()
    }

    /// 열 장면. nil 이면 인자 값이 틀림(장면 진행이 `failed unknown-scene` 을 쓴다).
    let scene: ScreenshotScene?
    /// 한국어 샘플을 쓴다 (앱이 보이는 언어가 ko). 아니면 영어 (ko·en 밖이면 앱이 영어로 보이는 것과 같다).
    let isKorean: Bool

    /// `ProcessInfo.arguments` 로 읽는다 (UserDefaults 인자 도메인을 거치지 않아 `.standard` 를 건드리지 않는다).
    static func current(
      arguments: [String] = ProcessInfo.processInfo.arguments,
      preferredLocalization: String? = Bundle.main.preferredLocalizations.first
    ) -> ScreenshotScenario? {
      guard let index = arguments.firstIndex(of: self.argumentKey) else { return nil }
      let valueIndex = arguments.index(after: index)
      let scene = valueIndex < arguments.endIndex ? ScreenshotScene(rawValue: arguments[valueIndex]) : nil
      return ScreenshotScenario(scene: scene, isKorean: preferredLocalization == "ko")
    }
  }
#endif
