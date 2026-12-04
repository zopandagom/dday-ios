import AppPreferencesInterface
import Core
import DDayStoreInterface
import DDayStoreTesting
import Foundation
import Testing
@testable import WidgetFeature

struct CalendarWidgetContentBuilderTests {
  let folders = WidgetSample.folders

  /// `month` 가 nil 이면 오늘이 든 달 (이번 달).
  func content(
    _ dDays: [DDay],
    folderID: UUID? = nil,
    month: CalendarMonth? = nil,
    today: CalendarDay
  ) -> CalendarWidgetContent {
    CalendarWidgetContentBuilder.content(
      dDays: dDays,
      folders: self.folders,
      folderID: folderID,
      month: month ?? CalendarMonth(containing: today),
      today: today
    )
  }

  func cell(_ content: CalendarWidgetContent, _ day: CalendarDay) -> CalendarWidgetDay? {
    content.weeks.joined().compactMap(\.self).first { $0.day == day }
  }

  @Test(
    "오늘이 든 달의 4·5·6주 그리드 (앞뒤 달 칸은 nil)",
    arguments: [
      (2026, 2, 4, 0),
      (2026, 12, 5, 2),
      (2026, 8, 6, 6),
    ]
  )
  func weeks(year: Int, month: Int, weekCount: Int, leading: Int) {
    let content = self.content([], today: WidgetSample.day(year, month, 15))
    #expect(content.month == WidgetSample.month(year, month))
    #expect(content.weeks.count == weekCount)
    #expect(content.weeks.allSatisfy { $0.count == 7 })
    #expect(content.weeks[0].prefix(leading).allSatisfy { $0 == nil })
    #expect(content.weeks[0][leading]?.day == WidgetSample.day(year, month, 1))
    let days = content.weeks.joined().compactMap(\.self).map(\.day)
    #expect(days == WidgetSample.month(year, month).days)
  }

  @Test("오늘 칸만 오늘 표시")
  func today() {
    let today = WidgetSample.day(2026, 12, 4)
    let content = self.content([], today: today)
    #expect(content.today == today)
    #expect(content.weeks.joined().compactMap(\.self).filter(\.isToday).map(\.day) == [today])
  }

  @Test("이번 달: 오늘 표시, 이번 달 표시, ◀·▶ 보임")
  func thisMonthFlags() {
    let content = self.content([], today: WidgetSample.day(2026, 12, 4))
    #expect(content.isShowingThisMonth)
    #expect(content.canShowPreviousMonth)
    #expect(content.canShowNextMonth)
  }

  @Test("다른 달: 그 달 그리드·그 달 점, 오늘 칸 없음, 이번 달 아님")
  func otherMonth() {
    let today = WidgetSample.day(2026, 12, 4)
    let dDay = WidgetSample.dDay(1, WidgetSample.day(2027, 1, 9), folderID: self.folders[1].id)
    let thisMonthDDay = WidgetSample.dDay(2, WidgetSample.day(2026, 12, 9), folderID: self.folders[0].id)
    let content = self.content([dDay, thisMonthDDay], month: WidgetSample.month(2027, 1), today: today)
    #expect(content.month == WidgetSample.month(2027, 1))
    #expect(content.today == today)
    #expect(content.weeks.count == 6)
    #expect(content.weeks.joined().compactMap(\.self).map(\.day) == WidgetSample.month(2027, 1).days)
    #expect(content.weeks.joined().compactMap(\.self).allSatisfy { !$0.isToday })
    #expect(self.cell(content, WidgetSample.day(2027, 1, 9))?.dots == [.mint])
    #expect(content.weeks.joined().compactMap(\.self).filter { !$0.dots.isEmpty }.map(\.day) == [
      WidgetSample.day(2027, 1, 9),
    ])
    #expect(!content.isShowingThisMonth)
  }

  @Test("범위 끝: 9999-12 는 ▶ 숨김, 0001-01 은 ◀ 숨김")
  func rangeEnds() {
    let today = WidgetSample.day(2026, 12, 4)
    let last = self.content([], month: WidgetSample.month(9999, 12), today: today)
    #expect(!last.canShowNextMonth)
    #expect(last.canShowPreviousMonth)
    let first = self.content([], month: WidgetSample.month(1, 1), today: today)
    #expect(!first.canShowPreviousMonth)
    #expect(first.canShowNextMonth)
  }

  @Test("같은 날 점 순서: 디데이 날짜 → N주년, 같은 종류는 먼저 만든 것. 미분류·목록에 없는 폴더는 cloud")
  func dotOrder() throws {
    let day = WidgetSample.day(2026, 12, 10)
    let anniversary = WidgetSample.dDay(
      1,
      WidgetSample.day(2025, 12, 10),
      countingStyle: .dPlus,
      folderID: self.folders[2].id
    )
    let family = WidgetSample.dDay(2, day, folderID: self.folders[1].id)
    let unfiled = WidgetSample.dDay(3, day)
    let orphan = WidgetSample.dDay(4, day, folderID: WidgetSample.id(999))
    let content = self.content([anniversary, orphan, unfiled, family], today: WidgetSample.day(2026, 12, 4))
    let cell = try #require(self.cell(content, day))
    #expect(cell.dots == [.mint, .cloud, .cloud])
    #expect(cell.entryCount == 4)
    let twoOnly = self.content([anniversary, family], today: WidgetSample.day(2026, 12, 4))
    #expect(self.cell(twoOnly, day)?.dots == [.mint, .blushPink])
  }

  @Test("점은 최대 3개")
  func maxThreeDots() throws {
    let day = WidgetSample.day(2026, 12, 10)
    let dDays = (1 ... 5).map { WidgetSample.dDay($0, day, folderID: self.folders[$0 - 1].id) }
    let cell = try #require(self.cell(self.content(dDays, today: WidgetSample.day(2026, 12, 4)), day))
    #expect(cell.dots == [.peach, .mint, .blushPink])
    #expect(cell.entryCount == 5)
  }

  @Test("폴더를 고르면 그 폴더만, 지워진 폴더면 전체")
  func folderFilter() {
    let day = WidgetSample.day(2026, 12, 10)
    let inFamily = WidgetSample.dDay(1, day, folderID: self.folders[1].id)
    let unfiled = WidgetSample.dDay(2, day)
    let today = WidgetSample.day(2026, 12, 4)
    #expect(self.cell(self.content([inFamily, unfiled], folderID: self.folders[1].id, today: today), day)?
      .dots == [.mint])
    #expect(self.cell(self.content([inFamily, unfiled], folderID: WidgetSample.id(999), today: today), day)?.dots == [
      .mint,
      .cloud,
    ])
  }

  @Test("알림이 꺼진 기념일은 점이 없다 (앱 달력과 같은 켜짐 규칙)")
  func reminderOff() {
    let day = WidgetSample.day(2026, 12, 10)
    let off = WidgetSample.dDay(
      1,
      WidgetSample.day(2025, 12, 10),
      countingStyle: .dPlus,
      reminder: WidgetSample.reminder(isEnabled: false)
    )
    let anniversaryOff = WidgetSample.dDay(
      2,
      WidgetSample.day(2025, 12, 10),
      countingStyle: .dPlus,
      reminder: WidgetSample.reminder(anniversary: false)
    )
    let content = self.content([off, anniversaryOff], today: WidgetSample.day(2026, 12, 4))
    #expect(self.cell(content, day)?.dots == [])
  }
}

struct CalendarWidgetLoaderTests {
  let now = WidgetSample.date(2026, 11, 28, hour: 10)

  func load(
    _ reader: any DDayStoreReader,
    folderID: UUID? = nil,
    monthRecord: CalendarWidgetMonthRecord? = nil
  ) async -> CalendarWidgetLoader.Result {
    await CalendarWidgetLoader.load(
      reader: reader,
      folderID: folderID,
      monthRecord: monthRecord,
      now: self.now,
      timeZone: WidgetSample.seoul
    )
  }

  /// 항목마다 보는 달 (열 수 없음이면 nil).
  func months(_ result: CalendarWidgetLoader.Result) -> [CalendarMonth?] {
    result.entries.map { entry in
      guard case let .calendar(content) = entry.state else { return nil }
      return content.month
    }
  }

  /// 기록이 없을 때 항목들의 달: 11-28·29·30 → 11월, 12-01…05 → 12월.
  var defaultMonths: [CalendarMonth?] {
    Array(repeating: WidgetSample.month(2026, 11), count: 3) + Array(repeating: WidgetSample.month(2026, 12), count: 5)
  }

  @Test("성공: 8개·끝나면 다시, 항목마다 그 날의 달·오늘, 사진은 읽지 않는다")
  func success() async {
    let (dDay, image) = WidgetSample.photoDDay(1, WidgetSample.day(2026, 12, 3))
    let reader = RecordingDDayStoreReader(DDayStoreClientFake(dDays: [dDay], photoImages: [dDay.id: image]))
    let result = await self.load(reader)
    #expect(result.entries.count == 8)
    #expect(result.reloadAfter == nil)
    let months = result.entries.map { entry -> CalendarMonth? in
      guard case let .calendar(content) = entry.state else { return nil }
      #expect(content.today == entry.day)
      return content.month
    }
    #expect(months == [Array(repeating: WidgetSample.month(2026, 11), count: 3), Array(
      repeating: WidgetSample.month(2026, 12),
      count: 5
    )].flatMap(\.self))
    #expect(reader.calls == [.fetchAllWithoutPhotos, .fetchFolders])
  }

  @Test("오늘 넘긴 기록: 항목 0 은 기록의 달, 자정 항목들은 각 그 날의 달, 끝나면 다시")
  func turnedToday() async {
    let record = CalendarWidgetMonthRecord(month: WidgetSample.month(2027, 1), turnedOn: WidgetSample.day(2026, 11, 28))
    let result = await self.load(DDayStoreClientFake(), monthRecord: record)
    #expect(result.entries.count == 8)
    #expect(result.reloadAfter == nil)
    let expected: [CalendarMonth?] = [WidgetSample.month(2027, 1)] + self.defaultMonths.dropFirst()
    #expect(self.months(result) == expected)
  }

  @Test("어제 넘긴 기록: 항목 0 도 이번 달 (모두 기록 없을 때와 같다)")
  func turnedYesterday() async {
    let record = CalendarWidgetMonthRecord(month: WidgetSample.month(2027, 1), turnedOn: WidgetSample.day(2026, 11, 27))
    let result = await self.load(DDayStoreClientFake(), monthRecord: record)
    #expect(self.months(result) == self.defaultMonths)
  }

  @Test("기록 없음: 모두 그 날의 달")
  func noRecord() async {
    #expect(await self.months(self.load(DDayStoreClientFake())) == self.defaultMonths)
  }

  @Test("읽기 실패: 앱 열기 항목 하나·15분 뒤(넘긴 기록과 무관), 이전 실패 표시면 이전 실패")
  func failure() async {
    let fake = DDayStoreClientFake()
    fake.failNextCall(with: .loadFailed)
    let record = CalendarWidgetMonthRecord(month: WidgetSample.month(2027, 1), turnedOn: WidgetSample.day(2026, 11, 28))
    let result = await self.load(fake, monthRecord: record)
    #expect(result.entries.map(\.state) == [.unavailable(.openApp)])
    #expect(result.entries.first?.date == self.now)
    #expect(result.reloadAfter == self.now.addingTimeInterval(15 * 60))

    fake.migrationFailed = true
    fake.failNextCall(with: .loadFailed)
    let migration = await self.load(fake)
    #expect(migration.entries.map(\.state) == [.unavailable(.migrationFailed)])
    #expect(migration.reloadAfter == self.now.addingTimeInterval(15 * 60))
  }
}
