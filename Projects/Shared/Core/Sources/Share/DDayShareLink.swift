import Foundation

/// 디데이 공유 링크 (형식 v1) 만들기·읽기. 규칙의 기준은 docs/PRODUCT.md §2 "디데이 공유 링크 (형식 v1)" 행이고,
/// 웹 `site/share/share.js` 는 보여 주기 위한 형식 검사만 한다 (같은 입력의 판정 차이는 그 행에 적는다).
///
/// - 만들기: `https://zopandagom.github.io/dday-ios/share/#v=1&t=…&d=YYYY-MM-DD&cal=solar|lunar[&leap=1]&r=…&c=…`
///   `[&incl=1]`. `incl=1` 은 D-day 방식이고 당일을 1일로 셀 때만 넣는다(`DDaySchedule.includesStartDay`, 출시 전 v1 에 더한 키).
///   값은 JS `encodeURIComponent` 와 같은 허용 집합으로 퍼센트 인코딩한다(macOS swift·node 실행 값으로 같음을 확인).
///   만든 링크를 `parse(fragment:)` 로 다시 읽어 같은 내용이 아니면 링크를 만들지 않는다(앱이 스스로 거절할 링크를
///   공유하지 않는다: 예 지원 범위 밖 양력으로 저장된 옛 데이터).
/// - 읽기: 웹 주소(`https`, host `zopandagom.github.io`, 경로 `/dday-ios/share/…`)와 앱 전용 주소
///   (`zopandagom-dday://share`) 둘을 같은 규칙으로 읽는다. 내용은 `URLComponents.percentEncodedFragment`(`#` 뒤 원문)로
///   읽는다(`URL.fragment` 는 OS 에 따라 인코딩된 채로 온다).
/// - 링크의 값 문자열(`none`·`yearly`·`dday`·`dplus`·`dayone`·`solar`·`lunar`·`1`)은 저장 문자열(rawValue)과 따로 고정한다.
/// - 제목은 `trimmedCharacters`(`whitespacesAndNewlines` + U+FEFF)로 앞뒤를 정리해 OS 와 무관하게 같게 판정한다.
///   편집 화면(`.whitespacesAndNewlines` 만)과는 U+FEFF 처리만 다르다(U+FEFF 만인 제목은 저장돼도 링크 제목이 비어 [공유] 가
///   숨는다). JS `trim()` 과는 U+0085·U+200B 등이 달라 웹과 판정이 다를 수 있다(의도적 입력뿐이라 받아들인다).
public enum DDayShareLink {
  /// 공유할 때 만드는 주소의 `#` 앞.
  public static let webPrefix = "https://zopandagom.github.io/dday-ios/share/"
  /// 앱 전용 주소 scheme. App `Project.swift` 의 `CFBundleURLTypes`·`site/share/share.js` 의 `APP_URL_PREFIX` 와 복제다
  /// (바꾸면 함께 고친다).
  public static let appScheme = "zopandagom-dday"
  /// 제목 최대 글자 수 (앞뒤 공백을 정리한 뒤, `Character` 단위).
  public static let maximumTitleLength = 200

  static let webHost = "zopandagom.github.io"
  static let webPathPrefix = "/dday-ios/share/"
  static let appHost = "share"
  static let version = "1"

  // MARK: - 만들기

  /// 공유할 링크. 제목을 정리해 200자로 자르고(`sharingTitle`), 다시 읽어 `.valid` 이고 같은 내용일 때만 돌려준다.
  /// 그 밖에는 nil (상세는 공유 버튼을 숨긴다).
  public static func url(for content: DDayShareContent) -> URL? {
    guard let title = self.sharingTitle(content.title),
          let fragment = self.fragment(for: content),
          let url = URL(string: self.webPrefix + "#" + fragment),
          self.parse(fragment: fragment) == .valid(DDayShareContent(title: title, schedule: content.schedule))
    else {
      return nil
    }
    return url
  }

  /// 링크에 담을 제목: 앞뒤 공백·줄바꿈을 정리하고 200자(`Character`)보다 길면 앞 200자만, 자른 끝에 공백이 생기면 다시
  /// 정리한다(읽을 때 같은 값이 되게). 정리하면 비는 제목이면 nil. 공유 시트 미리보기 제목도 이 값을 쓴다.
  public static func sharingTitle(_ title: String) -> String? {
    let trimmed = self.trimmed(title)
    guard !trimmed.isEmpty else { return nil }
    return self.trimmed(String(trimmed.prefix(self.maximumTitleLength)))
  }

  /// `#` 뒤 (퍼센트 인코딩된 문자열). 키 순서는 `v`·`t`·`d`·`cal`·`leap`(윤달일 때만)·`r`·`c`·`incl`(D-day 당일 포함일 때만)
  /// 로 고정이다.
  /// 제목을 정리하면 비면 nil. 날짜가 앱이 고를 수 있는지는 보지 않는다(`url(for:)` 가 다시 읽어 본다).
  public static func fragment(for content: DDayShareContent) -> String? {
    guard let title = self.sharingTitle(content.title) else { return nil }
    let schedule = content.schedule
    var fields: [(String, String)] = [("v", self.version), ("t", title)]
    switch schedule.date {
    case let .solar(day):
      fields.append(("d", self.dateText(year: day.year, month: day.month, day: day.day)))
      fields.append(("cal", "solar"))
    case let .lunar(lunar):
      fields.append(("d", self.dateText(year: lunar.year, month: lunar.month, day: lunar.day)))
      fields.append(("cal", "lunar"))
      if lunar.isLeapMonth {
        fields.append(("leap", "1"))
      }
    }
    fields.append(("r", self.linkValue(schedule.repeatRule)))
    fields.append(("c", self.linkValue(schedule.countingStyle)))
    if schedule.includesStartDay {
      fields.append(("incl", "1"))
    }
    var parts: [String] = []
    for (key, value) in fields {
      guard let encodedKey = self.encoded(key), let encodedValue = self.encoded(value) else { return nil }
      parts.append(encodedKey + "=" + encodedValue)
    }
    return parts.joined(separator: "&")
  }

  // MARK: - 읽기

  /// 앱이 받은 URL. 공유 링크 주소가 아니면 nil (조용히 무시), 맞으면 `#` 뒤를 읽은 결과.
  /// scheme·host 는 대소문자를 가리지 않는다. 웹 주소는 경로가 `/dday-ios/share/` 로 시작해야 하고(AASA `components` 와 같은
  /// 범위), 앱 전용 주소는 host 가 `share` 이고 경로가 없거나 `/` 여야 한다.
  public static func read(_ url: URL) -> DDayShareLinkResult? {
    guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
          let scheme = components.scheme?.lowercased(),
          let host = components.host?.lowercased()
    else {
      return nil
    }
    switch scheme {
    case "https":
      guard host == self.webHost, components.path.hasPrefix(self.webPathPrefix) else { return nil }
    case self.appScheme:
      guard host == self.appHost, components.path.isEmpty || components.path == "/" else { return nil }
    default:
      return nil
    }
    return self.parse(fragment: components.percentEncodedFragment)
  }

  /// `#` 뒤(퍼센트 인코딩된 원문, nil 은 `#` 없음)를 읽는다. 비었으면 열 내용이 없어 `.invalid`.
  public static func parse(fragment: String?) -> DDayShareLinkResult {
    guard let fragment, !fragment.isEmpty, let fields = self.fields(fragment) else { return .invalid }
    guard let version = fields["v"], self.isVersionNumber(version) else { return .invalid }
    guard version == self.version else { return .newerVersion }
    guard let content = self.content(fields) else { return .invalid }
    return .valid(content)
  }

  // MARK: - Private

  /// 인코딩하지 않는 문자 (JS `encodeURIComponent` 와 같다).
  private static let unreserved = CharacterSet(
    charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.!~*'()"
  )

  private static func encoded(_ text: String) -> String? {
    text.addingPercentEncoding(withAllowedCharacters: self.unreserved)
  }

  /// `+` 를 공백으로 바꾼 뒤 퍼센트 디코딩 (JS `decodeURIComponent(value.replace(/\+/g, " "))` 와 같은 곳에서 실패한다).
  private static func decoded(_ text: Substring) -> String? {
    text.replacingOccurrences(of: "+", with: " ").removingPercentEncoding
  }

  /// 제목 앞뒤에서 지우는 글자: `whitespacesAndNewlines` 에 U+FEFF(BOM·zero width no-break space)를 더한다.
  /// U+FEFF 가 `whitespacesAndNewlines` 에 드는지는 Foundation 버전마다 달라서(macOS 27.2 에서는 빠짐) 직접 넣어
  /// 어느 OS 에서든 같은 링크를 같게 판정한다. JS `trim()` 도 U+FEFF 를 지운다.
  private static let trimmedCharacters = CharacterSet.whitespacesAndNewlines
    .union(CharacterSet(charactersIn: "\u{FEFF}"))

  private static func trimmed(_ text: String) -> String {
    text.trimmingCharacters(in: self.trimmedCharacters)
  }

  /// `키=값` 을 `&` 로 나눠 디코딩한 사전. 빈 조각·`=` 없는 조각·디코딩 실패·같은 키 두 번이면 nil.
  /// 값 안의 `%26` 은 디코딩 전에 나누므로 나뉘지 않는다.
  private static func fields(_ fragment: String) -> [String: String]? {
    var fields: [String: String] = [:]
    for piece in fragment.split(separator: "&", omittingEmptySubsequences: false) {
      guard let equals = piece.firstIndex(of: "="),
            let key = self.decoded(piece[..<equals]),
            let value = self.decoded(piece[piece.index(after: equals)...]),
            fields[key] == nil
      else {
        return nil
      }
      fields[key] = value
    }
    return fields
  }

  /// ASCII `[1-9][0-9]*` (정수로 바꾸지 않는다: 큰 수도 넘침 없이 새 버전으로 본다).
  private static func isVersionNumber(_ text: String) -> Bool {
    let bytes = Array(text.utf8)
    guard let first = bytes.first, (UInt8(ascii: "1") ... UInt8(ascii: "9")).contains(first) else { return false }
    return bytes.dropFirst().allSatisfy(self.isASCIIDigit)
  }

  private static func isASCIIDigit(_ byte: UInt8) -> Bool {
    (UInt8(ascii: "0") ... UInt8(ascii: "9")).contains(byte)
  }

  /// 형식 버전 1 의 내용. 하나라도 틀리면 nil. `incl` 은 없으면 꺼짐, 있으면 값이 `1` 이고 `c=dday` 여야 한다
  /// (쓰기가 만들 수 없는 조합은 `leap` 처럼 링크 전체를 거절한다).
  private static func content(_ fields: [String: String]) -> DDayShareContent? {
    let title = self.trimmed(fields["t"] ?? "")
    guard !title.isEmpty, title.count <= self.maximumTitleLength,
          let date = self.date(fields),
          let repeatRule = fields["r"].flatMap(self.repeatRule),
          let countingStyle = fields["c"].flatMap(self.countingStyle)
    else {
      return nil
    }
    var includesStartDay = false
    if let incl = fields["incl"] {
      guard incl == "1", countingStyle == .dDay else { return nil }
      includesStartDay = true
    }
    return DDayShareContent(
      title: title,
      schedule: DDaySchedule(
        date: date,
        repeatRule: repeatRule,
        countingStyle: countingStyle,
        includesStartDay: includesStartDay
      )
    )
  }

  /// `d`·`cal`·`leap` 로 앱이 고를 수 있는 날짜. 양력은 있는 날이고 음력 변환 지원 범위(1900-01-31~2050-12-31) 안,
  /// 음력은 음력 표에 있는 날(그해 윤달·그 달 일수·변환 상한)이어야 한다.
  private static func date(_ fields: [String: String]) -> DDayDate? {
    var isLeapMonth = false
    if let leap = fields["leap"] {
      guard fields["cal"] == "lunar", leap == "1" else { return nil }
      isLeapMonth = true
    }
    guard let parts = fields["d"].flatMap(self.dateParts) else { return nil }
    let (year, month, day) = (parts.year, parts.month, parts.day)
    switch fields["cal"] {
    case "solar":
      guard let solar = CalendarDay(year: year, month: month, day: day),
            KoreanLunarCalendar.supportedSolarRange.contains(solar)
      else {
        return nil
      }
      return .solar(solar)
    case "lunar":
      guard (1 ... 12).contains(month), (1 ... 30).contains(day) else { return nil }
      let lunar = LunarDate(year: year, month: month, day: day, isLeapMonth: isLeapMonth)
      guard KoreanLunarCalendar.solarDay(from: lunar) != nil else { return nil }
      return .lunar(lunar)
    default:
      return nil
    }
  }

  /// `YYYY-MM-DD` (ASCII 숫자만, 정확히 10바이트)의 연·월·일. 전각·다른 문자 체계 숫자는 받지 않는다.
  private struct DateParts {
    let year: Int
    let month: Int
    let day: Int
  }

  private static func dateParts(_ text: String) -> DateParts? {
    let bytes = Array(text.utf8)
    guard bytes.count == 10, bytes[4] == UInt8(ascii: "-"), bytes[7] == UInt8(ascii: "-") else { return nil }
    let digitIndices = [0, 1, 2, 3, 5, 6, 8, 9]
    guard digitIndices.allSatisfy({ self.isASCIIDigit(bytes[$0]) }) else { return nil }
    func number(_ range: Range<Int>) -> Int {
      bytes[range].reduce(0) { $0 * 10 + Int($1 - UInt8(ascii: "0")) }
    }
    return DateParts(year: number(0 ..< 4), month: number(5 ..< 7), day: number(8 ..< 10))
  }

  /// 0 을 채운 `YYYY-MM-DD`.
  private static func dateText(year: Int, month: Int, day: Int) -> String {
    self.padded(year, width: 4) + "-" + self.padded(month, width: 2) + "-" + self.padded(day, width: 2)
  }

  private static func padded(_ number: Int, width: Int) -> String {
    let text = String(number)
    return String(repeating: "0", count: max(0, width - text.count)) + text
  }

  private static func linkValue(_ rule: RepeatRule) -> String {
    switch rule {
    case .none: "none"
    case .yearly: "yearly"
    }
  }

  private static func linkValue(_ style: CountingStyle) -> String {
    switch style {
    case .dDay: "dday"
    case .dPlus: "dplus"
    case .dayOne: "dayone"
    }
  }

  private static func repeatRule(_ value: String) -> RepeatRule? {
    switch value {
    case "none": RepeatRule.none
    case "yearly": .yearly
    default: nil
    }
  }

  private static func countingStyle(_ value: String) -> CountingStyle? {
    switch value {
    case "dday": .dDay
    case "dplus": .dPlus
    case "dayone": .dayOne
    default: nil
    }
  }
}
