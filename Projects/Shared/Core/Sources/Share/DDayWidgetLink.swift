import Foundation

/// 위젯 탭 주소 만들기·읽기. 앱 전용 scheme(`DDayShareLink.appScheme`)의 host `widget` 을 쓴다.
///
/// - 디데이: `zopandagom-dday://widget/dday/<uuid 소문자>` → 그 디데이 상세 (알림 탭과 같은 판단).
/// - 달력 날짜 칸: `zopandagom-dday://widget/calendar/YYYY-MM-DD` → 앱 달력의 그 날.
/// - 담는 것은 디데이 id·날짜뿐이고 기기 안 화면 이동에만 쓴다 (공유 링크 약속과 무관, 밖으로 보내지 않는다).
///   다른 앱도 이 주소를 열 수 있지만 할 수 있는 일은 이미 있는 상세·달력 열기뿐이다 (저장·외부 전송 없음).
/// - `DDayShareLink.read` 는 host `share` 만 받으므로 두 주소는 겹치지 않는다.
public enum DDayWidgetLink {
  /// 위젯 탭이 가리키는 곳.
  public enum Destination: Hashable, Sendable {
    /// 그 디데이 상세.
    case dDay(UUID)
    /// 앱 달력의 그 날.
    case calendarDay(CalendarDay)
  }

  static let host = "widget"
  static let dDayPath = "dday"
  static let calendarPath = "calendar"

  // MARK: - 만들기

  /// 디데이 위젯 탭 주소 (`…/dday/<uuid 소문자>`). 만들 수 없으면 nil (부르는 쪽은 주소 없이 앱만 연다).
  public static func dDayURL(id: UUID) -> URL? {
    self.url(self.dDayPath, id.uuidString.lowercased())
  }

  /// 달력 위젯 날짜 칸 탭 주소 (`…/calendar/YYYY-MM-DD`, 0 을 채운다). 만들 수 없으면 nil.
  public static func calendarURL(day: CalendarDay) -> URL? {
    self.url(self.calendarPath, self.dateText(day))
  }

  // MARK: - 읽기

  /// scheme·host 는 대소문자를 가리지 않는다. 경로가 정확히 두 조각(`dday/<UUID>` 또는 `calendar/YYYY-MM-DD`)이고
  /// 값이 맞을 때만 읽는다 (빈 조각·끝 `/`·쿼리·`#` 가 있으면 nil). 날짜는 `CalendarDay` 로 있는 날짜만. 그 밖은 nil.
  public static func read(_ url: URL) -> Destination? {
    guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
          components.scheme?.lowercased() == DDayShareLink.appScheme,
          components.host?.lowercased() == self.host,
          components.query == nil, components.fragment == nil,
          components.path.hasPrefix("/")
    else {
      return nil
    }
    let segments = components.path.dropFirst().split(separator: "/", omittingEmptySubsequences: false)
    guard segments.count == 2, let kind = segments.first, let value = segments.last else { return nil }
    switch String(kind) {
    case self.dDayPath:
      return UUID(uuidString: String(value)).map(Destination.dDay)
    case self.calendarPath:
      return self.day(from: value).map(Destination.calendarDay)
    default:
      return nil
    }
  }

  // MARK: - Private

  /// `zopandagom-dday://widget/<kind>/<value>`. scheme·host·경로를 `URLComponents` 로 조립한다 (강제 언래핑 없이).
  private static func url(_ kind: String, _ value: String) -> URL? {
    var components = URLComponents()
    components.scheme = DDayShareLink.appScheme
    components.host = self.host
    components.path = "/\(kind)/\(value)"
    return components.url
  }

  /// 정확히 `YYYY-MM-DD`(숫자 4·2·2, 구분자 `-`)이고 있는 날짜일 때만.
  private static func day(from text: Substring) -> CalendarDay? {
    let characters = Array(text)
    guard characters.count == 10, characters[4] == "-", characters[7] == "-" else { return nil }
    func number(_ range: Range<Int>) -> Int? {
      let part = characters[range]
      guard part.allSatisfy({ $0.isASCII && $0.isNumber }) else { return nil }
      return Int(String(part))
    }
    guard let year = number(0 ..< 4), let month = number(5 ..< 7), let day = number(8 ..< 10) else { return nil }
    return CalendarDay(year: year, month: month, day: day)
  }

  /// 0 을 채운 `YYYY-MM-DD`.
  private static func dateText(_ day: CalendarDay) -> String {
    func padded(_ number: Int, width: Int) -> String {
      let text = String(number)
      return String(repeating: "0", count: max(0, width - text.count)) + text
    }
    return padded(day.year, width: 4) + "-" + padded(day.month, width: 2) + "-" + padded(day.day, width: 2)
  }
}
