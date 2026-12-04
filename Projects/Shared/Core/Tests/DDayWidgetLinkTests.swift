import Core
import Foundation
import Testing

struct DDayWidgetLinkTests {
  /// 테스트라 강제 언래핑을 쓴다.
  private static func url(_ text: String) -> URL {
    URL(string: text)!
  }

  private static let id = UUID(uuidString: "6F9619FF-8B86-D011-B42D-00C04FC964FF")!

  // MARK: - 만들기·왕복

  @Test("디데이 주소는 host widget·경로 dday·소문자 UUID 이고 다시 읽으면 같은 id")
  func dDayURLRoundTrip() throws {
    let url = try #require(DDayWidgetLink.dDayURL(id: Self.id))
    #expect(url.absoluteString == "zopandagom-dday://widget/dday/6f9619ff-8b86-d011-b42d-00c04fc964ff")
    #expect(DDayWidgetLink.read(url) == .dDay(Self.id))
  }

  @Test("달력 주소는 0 을 채운 YYYY-MM-DD 이고 다시 읽으면 같은 날", arguments: [
    (2026, 12, 4, "2026-12-04"),
    (2027, 1, 1, "2027-01-01"),
    (12, 3, 9, "0012-03-09"),
    (2028, 2, 29, "2028-02-29"),
  ])
  func calendarURLRoundTrip(year: Int, month: Int, day: Int, text: String) throws {
    let calendarDay = try #require(CalendarDay(year: year, month: month, day: day))
    let url = try #require(DDayWidgetLink.calendarURL(day: calendarDay))
    #expect(url.absoluteString == "zopandagom-dday://widget/calendar/" + text)
    #expect(DDayWidgetLink.read(url) == .calendarDay(calendarDay))
  }

  // MARK: - 읽기

  @Test("scheme·host 는 대소문자를 가리지 않는다", arguments: [
    "ZOPANDAGOM-DDAY://WIDGET/dday/6f9619ff-8b86-d011-b42d-00c04fc964ff",
    "Zopandagom-Dday://Widget/dday/6F9619FF-8B86-D011-B42D-00C04FC964FF",
  ])
  func readIgnoresSchemeAndHostCase(text: String) {
    #expect(DDayWidgetLink.read(Self.url(text)) == .dDay(Self.id))
  }

  @Test("다른 scheme·host 는 읽지 않는다 (공유 링크 host share 포함)", arguments: [
    "https://widget/dday/6f9619ff-8b86-d011-b42d-00c04fc964ff",
    "other-app://widget/dday/6f9619ff-8b86-d011-b42d-00c04fc964ff",
    "zopandagom-dday://share/dday/6f9619ff-8b86-d011-b42d-00c04fc964ff",
    "zopandagom-dday://share#v=1&t=a&d=2026-03-01&cal=solar&r=none&c=dday",
    "zopandagom-dday:///dday/6f9619ff-8b86-d011-b42d-00c04fc964ff",
  ])
  func readRejectsOtherSchemeOrHost(text: String) {
    #expect(DDayWidgetLink.read(Self.url(text)) == nil)
  }

  @Test("경로가 정확히 두 조각이 아니면 읽지 않는다", arguments: [
    "zopandagom-dday://widget",
    "zopandagom-dday://widget/",
    "zopandagom-dday://widget/dday",
    "zopandagom-dday://widget/dday/",
    "zopandagom-dday://widget/dday/6f9619ff-8b86-d011-b42d-00c04fc964ff/",
    "zopandagom-dday://widget/dday/6f9619ff-8b86-d011-b42d-00c04fc964ff/extra",
    "zopandagom-dday://widget//dday/6f9619ff-8b86-d011-b42d-00c04fc964ff",
    "zopandagom-dday://widget/calendar/2026/12/04",
  ])
  func readRejectsWrongSegmentCount(text: String) {
    #expect(DDayWidgetLink.read(Self.url(text)) == nil)
  }

  @Test("모르는 종류·쿼리·# 가 붙으면 읽지 않는다", arguments: [
    "zopandagom-dday://widget/folder/6f9619ff-8b86-d011-b42d-00c04fc964ff",
    "zopandagom-dday://widget/DDAY/6f9619ff-8b86-d011-b42d-00c04fc964ff",
    "zopandagom-dday://widget/dday/6f9619ff-8b86-d011-b42d-00c04fc964ff?x=1",
    "zopandagom-dday://widget/calendar/2026-12-04#x",
  ])
  func readRejectsUnknownKindOrExtras(text: String) {
    #expect(DDayWidgetLink.read(Self.url(text)) == nil)
  }

  @Test("잘못된 UUID 는 읽지 않는다", arguments: [
    "zopandagom-dday://widget/dday/not-a-uuid",
    "zopandagom-dday://widget/dday/6f9619ff8b86d011b42d00c04fc964ff",
    "zopandagom-dday://widget/dday/6f9619ff-8b86-d011-b42d-00c04fc964f",
  ])
  func readRejectsInvalidUUID(text: String) {
    #expect(DDayWidgetLink.read(Self.url(text)) == nil)
  }

  @Test("없는 날짜·형식이 틀린 날짜는 읽지 않는다", arguments: [
    "2026-02-30", // 없는 날짜
    "2026-13-01",
    "0000-01-01",
    "2026-2-03", // 0 채움 없음
    "26-02-03",
    "2026/02/03",
    "2026-02-03x",
    "%EF%BC%92%EF%BC%90%EF%BC%92%EF%BC%96-02-03", // 전각 숫자 "２０２６" (퍼센트 인코딩)
    "+026-02-03",
    "abcd-ef-gh",
  ])
  func readRejectsInvalidDate(text: String) {
    #expect(DDayWidgetLink.read(Self.url("zopandagom-dday://widget/calendar/" + text)) == nil)
  }

  @Test("위젯 주소는 공유 링크로 읽히지 않는다")
  func widgetURLIsNotShareLink() throws {
    let dDayURL = try #require(DDayWidgetLink.dDayURL(id: Self.id))
    let day = try #require(CalendarDay(year: 2026, month: 12, day: 4))
    let calendarURL = try #require(DDayWidgetLink.calendarURL(day: day))
    #expect(DDayShareLink.read(dDayURL) == nil)
    #expect(DDayShareLink.read(calendarURL) == nil)
  }
}
