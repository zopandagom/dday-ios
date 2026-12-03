import Core
import Foundation
import Testing

/// 테스트 값 만들기. 테스트라 강제 언래핑을 쓴다.
private enum ShareSample {
  static func solar(_ year: Int, _ month: Int, _ day: Int) -> DDayDate {
    .solar(CalendarDay(year: year, month: month, day: day)!)
  }

  static func lunar(_ year: Int, _ month: Int, _ day: Int, leap: Bool = false) -> DDayDate {
    .lunar(LunarDate(year: year, month: month, day: day, isLeapMonth: leap))
  }

  static func content(
    _ title: String = "a",
    _ date: DDayDate = solar(2026, 3, 1),
    repeatRule: RepeatRule = .none,
    countingStyle: CountingStyle = .dDay
  ) -> DDayShareContent {
    DDayShareContent(
      title: title,
      schedule: DDaySchedule(date: date, repeatRule: repeatRule, countingStyle: countingStyle)
    )
  }

  /// 읽기 판정 표의 기준 입력 (양력 2026-03-01, 반복 없음, D-day, 제목 "a").
  static let base = "v=1&t=a&d=2026-03-01&cal=solar&r=none&c=dday"

  /// 기준 입력의 `d`·`cal` 부분만 바꾼다.
  static func dated(_ dateAndCalendar: String) -> String {
    "v=1&t=a&\(dateAndCalendar)&r=none&c=dday"
  }

  /// 기준 입력의 `t` 만 바꾼다 (인코딩된 값).
  static func titled(_ encodedTitle: String) -> String {
    "v=1&t=\(encodedTitle)&d=2026-03-01&cal=solar&r=none&c=dday"
  }

  static func url(_ text: String) -> URL {
    URL(string: text)!
  }
}

struct DDayShareLinkTests {
  // MARK: 만들기

  @Test(
    "양력·음력·윤달 링크의 # 뒤는 키 순서가 고정이고 날짜는 0 을 채우며 leap 은 윤달일 때만 붙는다",
    arguments: [
      (ShareSample.solar(2026, 3, 1), "v=1&t=a&d=2026-03-01&cal=solar&r=none&c=dday"),
      (ShareSample.lunar(2026, 1, 5), "v=1&t=a&d=2026-01-05&cal=lunar&r=none&c=dday"),
      (ShareSample.lunar(2023, 2, 15, leap: true), "v=1&t=a&d=2023-02-15&cal=lunar&leap=1&r=none&c=dday"),
      (ShareSample.solar(1900, 1, 31), "v=1&t=a&d=1900-01-31&cal=solar&r=none&c=dday"),
    ]
  )
  func fragmentLayout(date: DDayDate, expected: String) {
    #expect(DDayShareLink.fragment(for: ShareSample.content("a", date)) == expected)
  }

  @Test(
    "반복·세는 방식은 저장 문자열과 따로 고정한 링크 값으로 담는다",
    arguments: [
      (RepeatRule.none, CountingStyle.dDay, "r=none&c=dday"),
      (.yearly, .dDay, "r=yearly&c=dday"),
      (.none, .dPlus, "r=none&c=dplus"),
      (.none, .dayOne, "r=none&c=dayone"),
      (.yearly, .dPlus, "r=yearly&c=dplus"),
    ]
  )
  func fragmentValues(repeatRule: RepeatRule, countingStyle: CountingStyle, suffix: String) throws {
    let content = ShareSample.content(repeatRule: repeatRule, countingStyle: countingStyle)
    let fragment = try #require(DDayShareLink.fragment(for: content))
    #expect(fragment == "v=1&t=a&d=2026-03-01&cal=solar&" + suffix)
  }

  @Test("제목은 encodeURIComponent 와 같게 인코딩한다 (macOS node 실행 값)")
  func titleEncoding() throws {
    let fragment = try #require(DDayShareLink.fragment(for: ShareSample.content("a b+c&d=é😀#%/?")))
    #expect(fragment == ShareSample.titled("a%20b%2Bc%26d%3D%C3%A9%F0%9F%98%80%23%25%2F%3F"))

    let unreserved = try #require(DDayShareLink.fragment(for: ShareSample.content("Az09-_.!~*'()")))
    #expect(unreserved == ShareSample.titled("Az09-_.!~*'()"))

    let korean = try #require(DDayShareLink.fragment(for: ShareSample.content("우리 100일 🎉")))
    #expect(korean == ShareSample.titled("%EC%9A%B0%EB%A6%AC%20100%EC%9D%BC%20%F0%9F%8E%89"))
  }

  @Test("제목은 앞뒤 공백·줄바꿈을 정리해 담고, 정리하면 비는 제목은 링크를 만들지 않는다")
  func titleTrimming() {
    #expect(DDayShareLink.fragment(for: ShareSample.content("  a \n")) == ShareSample.base)
    #expect(DDayShareLink.sharingTitle(" \t우리 \n") == "우리")
    #expect(DDayShareLink.fragment(for: ShareSample.content(" \n\t ")) == nil)
    #expect(DDayShareLink.url(for: ShareSample.content("   ")) == nil)
    #expect(DDayShareLink.sharingTitle("") == nil)
    // U+FEFF 는 Foundation 버전과 무관하게 지운다 (macOS 27.2 의 whitespacesAndNewlines 에는 없다)
    #expect(DDayShareLink.sharingTitle("\u{FEFF}우리\u{FEFF}") == "우리")
    #expect(DDayShareLink.sharingTitle("\u{FEFF}") == nil)
  }

  @Test("200자보다 긴 제목은 앞 200자(Character, 가족 이모지도 한 글자)만 담는다")
  func titleTruncation() throws {
    let family = "👨‍👩‍👧‍👦"
    let long = String(repeating: family, count: 201)
    let title = try #require(DDayShareLink.sharingTitle(long))
    #expect(title == String(repeating: family, count: 200))
    #expect(title.count == DDayShareLink.maximumTitleLength)

    let url = try #require(DDayShareLink.url(for: ShareSample.content(long)))
    #expect(DDayShareLink.read(url) == .valid(ShareSample.content(title)))

    let exact = String(repeating: "가", count: 200)
    #expect(DDayShareLink.sharingTitle(exact) == exact)
  }

  @Test("자른 끝에 공백이 생기면 다시 정리한다 (읽을 때 같은 값)")
  func titleTruncationRetrims() throws {
    let title = String(repeating: "a", count: 199) + " b"
    let shared = try #require(DDayShareLink.sharingTitle(title))
    #expect(shared == String(repeating: "a", count: 199))
    let url = try #require(DDayShareLink.url(for: ShareSample.content(title)))
    #expect(DDayShareLink.read(url) == .valid(ShareSample.content(shared)))
  }

  @Test(
    "앱이 스스로 거절할 날짜로 저장된 디데이는 링크를 만들지 않는다",
    arguments: [
      ShareSample.solar(1800, 5, 5),
      ShareSample.solar(1900, 1, 30),
      ShareSample.solar(2051, 1, 1),
      ShareSample.lunar(2026, 2, 15, leap: true),
      ShareSample.lunar(2026, 2, 30),
      ShareSample.lunar(2050, 11, 19),
    ]
  )
  func unsupportedDateHasNoURL(date: DDayDate) {
    #expect(DDayShareLink.url(for: ShareSample.content("a", date)) == nil)
  }

  @Test("url 은 웹 주소 + # + fragment 이고 다시 인코딩되지 않는다")
  func urlString() throws {
    let content = ShareSample.content("우리 (100)일!*'~", ShareSample.lunar(2023, 2, 15, leap: true), repeatRule: .yearly)
    let fragment = try #require(DDayShareLink.fragment(for: content))
    let url = try #require(DDayShareLink.url(for: content))
    #expect(url.absoluteString == DDayShareLink.webPrefix + "#" + fragment)
    #expect(DDayShareLink.webPrefix == "https://zopandagom.github.io/dday-ios/share/")
    #expect(DDayShareLink.appScheme == "zopandagom-dday")
  }

  // MARK: 왕복

  @Test(
    "만든 링크를 다시 읽으면 같은 내용이다",
    arguments: [
      ShareSample.solar(2026, 3, 1),
      ShareSample.solar(2024, 2, 29),
      ShareSample.lunar(2026, 1, 5),
      ShareSample.lunar(2023, 2, 15, leap: true),
      ShareSample.lunar(2050, 11, 18),
    ],
    [
      (RepeatRule.none, CountingStyle.dDay),
      (.yearly, .dDay),
      (.none, .dPlus),
      (.yearly, .dayOne),
    ]
  )
  func roundTrip(date: DDayDate, rules: (RepeatRule, CountingStyle)) throws {
    for title in ["우리 100일 🎉", "a+b c&d=e#f%g", "👨‍👩‍👧‍👦 가족", "Tab\tinside"] {
      let content = ShareSample.content(title, date, repeatRule: rules.0, countingStyle: rules.1)
      let url = try #require(DDayShareLink.url(for: content))
      #expect(DDayShareLink.read(url) == .valid(content))
      let fragment = try #require(DDayShareLink.fragment(for: content))
      #expect(DDayShareLink.read(ShareSample.url("zopandagom-dday://share#" + fragment)) == .valid(content))
    }
  }

  // MARK: 읽기 주소

  @Test(
    "웹·앱 전용 공유 주소면 # 뒤를 읽는다 (scheme·host 대소문자 무시)",
    arguments: [
      "https://zopandagom.github.io/dday-ios/share/#",
      "https://zopandagom.github.io/dday-ios/share/index.html#",
      "https://ZOPANDAGOM.GitHub.io/dday-ios/share/#",
      "HTTPS://zopandagom.github.io/dday-ios/share/#",
      "zopandagom-dday://share#",
      "zopandagom-dday://share/#",
      "ZOPANDAGOM-DDAY://Share#",
    ]
  )
  func readsShareAddresses(prefix: String) {
    #expect(DDayShareLink.read(ShareSample.url(prefix + ShareSample.base)) == .valid(ShareSample.content()))
  }

  @Test(
    "공유 링크 주소가 아니면 nil 이다 (조용히 무시)",
    arguments: [
      "https://example.com/dday-ios/share/#",
      "https://zopandagom.github.io/dday-ios/privacy.html#",
      "https://zopandagom.github.io/dday-ios/#",
      "https://zopandagom.github.io/share/#",
      "http://zopandagom.github.io/dday-ios/share/#",
      "zopandagom-dday://other#",
      "zopandagom-dday://share/x#",
      "other-app://share#",
    ]
  )
  func ignoresOtherAddresses(prefix: String) {
    #expect(DDayShareLink.read(ShareSample.url(prefix + ShareSample.base)) == nil)
  }

  @Test("공유 주소인데 # 이 없거나 비었으면 열 내용이 없어 거절한다")
  func missingFragment() {
    #expect(DDayShareLink.read(ShareSample.url("https://zopandagom.github.io/dday-ios/share/")) == .invalid)
    #expect(DDayShareLink.read(ShareSample.url("https://zopandagom.github.io/dday-ios/share/#")) == .invalid)
    #expect(DDayShareLink.read(ShareSample.url("zopandagom-dday://share")) == .invalid)
    #expect(DDayShareLink.parse(fragment: nil) == .invalid)
    #expect(DDayShareLink.parse(fragment: "") == .invalid)
  }

  // MARK: 읽기 판정 (docs/PRODUCT.md "디데이 공유 링크" 행·site/share/share.js 대조표의 앱 열)

  @Test(
    "정상 링크는 읽은 내용으로 받는다",
    arguments: [
      (ShareSample.base, ShareSample.content()),
      (ShareSample.titled("a%20b%2Bc"), ShareSample.content("a b+c")),
      (ShareSample.titled("a+b"), ShareSample.content("a b")),
      (ShareSample.titled("%c3%a9"), ShareSample.content("é")),
      (ShareSample.titled("%20%20a%20"), ShareSample.content("a")),
      (ShareSample.titled("%C2%85x"), ShareSample.content("x")),
      (ShareSample.base + "&x=1", ShareSample.content()),
      (ShareSample.base + "&=x", ShareSample.content()),
      ("c=dday&r=none&cal=solar&d=2026-03-01&t=a&v=1", ShareSample.content()),
      (ShareSample.dated("d=2024-02-29&cal=solar"), ShareSample.content("a", ShareSample.solar(2024, 2, 29))),
      (ShareSample.dated("d=1900-01-31&cal=solar"), ShareSample.content("a", ShareSample.solar(1900, 1, 31))),
      (ShareSample.dated("d=2050-12-31&cal=solar"), ShareSample.content("a", ShareSample.solar(2050, 12, 31))),
      (
        ShareSample.dated("d=2023-02-15&cal=lunar&leap=1"),
        ShareSample.content("a", ShareSample.lunar(2023, 2, 15, leap: true))
      ),
      (ShareSample.dated("d=2026-01-30&cal=lunar"), ShareSample.content("a", ShareSample.lunar(2026, 1, 30))),
      (ShareSample.dated("d=2050-11-18&cal=lunar"), ShareSample.content("a", ShareSample.lunar(2050, 11, 18))),
    ]
  )
  func validLinks(fragment: String, expected: DDayShareContent) {
    #expect(DDayShareLink.parse(fragment: fragment) == .valid(expected))
  }

  @Test(
    "형식 버전이 앱이 아는 것보다 크면 새 버전으로 구분한다",
    arguments: [
      "v=2&zzz=1",
      "v=2",
      "v=10&t=a",
      "v=99999999999999999999&t=a&d=2026-03-01&cal=solar&r=none&c=dday",
    ]
  )
  func newerVersion(fragment: String) {
    #expect(DDayShareLink.parse(fragment: fragment) == .newerVersion)
  }

  @Test(
    "형식이 틀렸거나 앱이 고를 수 없는 날짜면 링크 전체를 거절한다",
    arguments: [
      // 빈 값·언어 전환용 값 (웹은 빈 페이지 안내)
      "en", "ko",
      // 퍼센트 디코딩 실패
      ShareSample.titled("%zz"), ShareSample.titled("%"), ShareSample.titled("%ED%A0%80"),
      ShareSample.titled("%E0%A4"), ShareSample.titled("%C0%AF"),
      // 조각 형식·중복
      ShareSample.base + "&x=1&x=2", ShareSample.base + "&t=b", ShareSample.base + "&&", ShareSample.base + "&",
      ShareSample.base + "&a", "v=2&v=3", "v=2&zzz",
      // 버전
      "v=01&t=a", "v=0&t=a", "v=&t=a", "v=1.0&t=a", "v=%EF%BC%92&t=a", "t=a&d=2026-03-01&cal=solar&r=none&c=dday",
      // 제목
      ShareSample.titled("%20%20"), ShareSample.titled(""), "v=1&d=2026-03-01&cal=solar&r=none&c=dday",
      ShareSample.titled(String(repeating: "a", count: 201)),
      // 날짜 형식
      ShareSample.dated("d=2026-3-01&cal=solar"),
      ShareSample.dated("d=%EF%BC%92%EF%BC%90%EF%BC%92%EF%BC%96-03-01&cal=solar"),
      ShareSample.dated("d=2026/03/01&cal=solar"), ShareSample.dated("d=2026-03-01%20&cal=solar"),
      ShareSample.dated("cal=solar"),
      // 양력 날짜·범위
      ShareSample.dated("d=2025-02-29&cal=solar"), ShareSample.dated("d=0050-01-01&cal=solar"),
      ShareSample.dated("d=1900-01-30&cal=solar"), ShareSample.dated("d=2051-01-01&cal=solar"),
      ShareSample.dated("d=1800-05-05&cal=solar"), ShareSample.dated("d=2026-13-01&cal=solar"),
      // 음력 표 (2026 년은 윤달 없음, 2026 년 2월은 29일까지)
      ShareSample.dated("d=2026-02-15&cal=lunar&leap=1"), ShareSample.dated("d=2026-02-30&cal=lunar"),
      ShareSample.dated("d=1899-12-01&cal=lunar"), ShareSample.dated("d=2050-11-19&cal=lunar"),
      ShareSample.dated("d=2026-13-01&cal=lunar"), ShareSample.dated("d=2026-01-31&cal=lunar"),
      ShareSample.dated("d=2026-00-01&cal=lunar"),
      // cal·leap
      ShareSample.dated("d=2026-03-01&cal=Solar"), ShareSample.dated("d=2026-03-01"),
      ShareSample.dated("d=2026-03-01&cal=solar&leap=1"), ShareSample.dated("d=2023-02-15&cal=lunar&leap=0"),
      ShareSample.dated("d=2023-02-15&cal=lunar&leap="),
      // 제목이 U+FEFF 하나: 앱 정리 집합에 직접 넣어 OS 와 무관하게 빈 제목이 된다 (웹은 JS trim 이 지워 같은 거절)
      ShareSample.titled("%EF%BB%BF"),
      // r·c
      "v=1&t=a&d=2026-03-01&cal=solar&r=None&c=dday", "v=1&t=a&d=2026-03-01&cal=solar&r=&c=dday",
      "v=1&t=a&d=2026-03-01&cal=solar&r=none&c=dDay", "v=1&t=a&d=2026-03-01&cal=solar&r=none&c=constructor",
      "v=1&t=a&d=2026-03-01&cal=solar&c=dday", "v=1&t=a&d=2026-03-01&cal=solar&r=none",
    ]
  )
  func invalidLinks(fragment: String) {
    #expect(DDayShareLink.parse(fragment: fragment) == .invalid)
  }

  @Test("제목 200자는 받고, 글자마다 여러 코드포인트인 이모지 200자도 받는다")
  func titleLengthBoundary() throws {
    let exact = String(repeating: "a", count: 200)
    #expect(DDayShareLink.parse(fragment: ShareSample.titled(exact)) == .valid(ShareSample.content(exact)))

    let family = String(repeating: "👨‍👩‍👧‍👦", count: 200)
    let fragment = try #require(DDayShareLink.fragment(for: ShareSample.content(family)))
    #expect(DDayShareLink.parse(fragment: fragment) == .valid(ShareSample.content(family)))
  }
}
