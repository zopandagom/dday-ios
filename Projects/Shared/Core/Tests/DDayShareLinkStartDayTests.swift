import Core
import Foundation
import Testing

/// 공유 링크의 D-day 당일 포함 키 `incl` (출시 전 v1 에 더한 키).
struct DDayShareLinkStartDayTests {
  /// 기준 입력 (양력 2026-03-01, 반복 없음, D-day, 제목 "a").
  static let base = "v=1&t=a&d=2026-03-01&cal=solar&r=none"

  private func content(
    _ date: DDayDate = .solar(CalendarDay(year: 2026, month: 3, day: 1)!),
    repeatRule: RepeatRule = .none,
    includesStartDay: Bool
  ) -> DDayShareContent {
    DDayShareContent(
      title: "a",
      schedule: DDaySchedule(
        date: date,
        repeatRule: repeatRule,
        countingStyle: .dDay,
        includesStartDay: includesStartDay
      )
    )
  }

  // MARK: 만들기

  @Test("당일 포함 D-day 는 c 뒤에 incl=1 을 붙이고, 끄면 붙이지 않는다")
  func fragment() {
    #expect(DDayShareLink.fragment(for: self.content(includesStartDay: true)) == Self.base + "&c=dday&incl=1")
    #expect(DDayShareLink.fragment(for: self.content(includesStartDay: false)) == Self.base + "&c=dday")
  }

  @Test(
    "만든 링크를 다시 읽으면 같은 내용 (양력·음력 윤달, 반복 없음·매년)",
    arguments: [
      (DDayDate.solar(CalendarDay(year: 2026, month: 3, day: 1)!), RepeatRule.none),
      (.solar(CalendarDay(year: 2026, month: 3, day: 1)!), .yearly),
      (.lunar(LunarDate(year: 2023, month: 2, day: 15, isLeapMonth: true)), .none),
      (.lunar(LunarDate(year: 2023, month: 2, day: 15, isLeapMonth: true)), .yearly),
    ]
  )
  func roundTrip(date: DDayDate, repeatRule: RepeatRule) throws {
    let content = self.content(date, repeatRule: repeatRule, includesStartDay: true)
    let url = try #require(DDayShareLink.url(for: content))
    #expect(DDayShareLink.read(url) == .valid(content))
  }

  // MARK: 읽기

  @Test("incl=1 이면 켜짐, 키가 없으면 꺼짐")
  func readFlag() {
    #expect(DDayShareLink.parse(fragment: Self.base + "&c=dday&incl=1") == .valid(self.content(includesStartDay: true)))
    #expect(DDayShareLink.parse(fragment: Self.base + "&c=dday") == .valid(self.content(includesStartDay: false)))
  }

  @Test(
    "값이 1 이 아니거나 D-day 방식이 아니거나 두 번이면 링크 전체를 거절한다",
    arguments: [
      "&c=dday&incl=0",
      "&c=dday&incl=",
      "&c=dday&incl=true",
      "&c=dplus&incl=1",
      "&c=dayone&incl=1",
      "&c=dday&incl=1&incl=1",
    ]
  )
  func rejects(suffix: String) {
    #expect(DDayShareLink.parse(fragment: Self.base + suffix) == .invalid)
  }

  @Test("옵션만 다른 두 링크는 다른 내용이다")
  func flagDistinguishesContent() {
    let enabled = DDayShareLink.parse(fragment: Self.base + "&c=dday&incl=1")
    let disabled = DDayShareLink.parse(fragment: Self.base + "&c=dday")
    #expect(enabled != disabled)
  }
}
