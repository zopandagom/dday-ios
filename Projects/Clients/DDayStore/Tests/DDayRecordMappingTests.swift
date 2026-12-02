import Core
import DDayStoreInterface
import Foundation
import Testing
@testable import DDayStoreImpl

struct DDayRecordMappingTests {
  private static let createdAt = Date(timeIntervalSince1970: 1_700_000_000.25)
  private static let updatedAt = Date(timeIntervalSince1970: 1_800_000_000.5)

  private static func dDay(
    _ draft: DDayDraft,
    createdAt: Date = Self.createdAt,
    updatedAt: Date = Self.updatedAt
  ) -> DDay {
    DDay(
      id: Sample.id(1),
      title: draft.title,
      schedule: draft.schedule,
      reminder: draft.reminder,
      createdAt: createdAt,
      updatedAt: updatedAt,
      showsAge: draft.showsAge
    )
  }

  /// 2025년 음력은 윤6월이 있고(`KoreanLunarCalendar.leapMonth(in: 2025) == 6`), 2026년 음력 1월은 30일까지 있다.
  static let roundTripCases: [DDay] = [
    Self.dDay(Sample.draft(date: Sample.solar(2026, 11, 26))),
    Self.dDay(Sample.draft(date: Sample.solar(2024, 2, 29))),
    Self.dDay(Sample.draft(date: Sample.lunar(2026, 1, 1))),
    Self.dDay(Sample.draft(date: Sample.lunar(2025, 6, 15, leap: true))),
    Self.dDay(Sample.draft(date: Sample.lunar(2026, 1, 30))),
    Self.dDay(Sample.draft(reminder: Sample.reminder(isEnabled: false, time: Sample.time(20, 30), days: [2, 7]))),
    Self.dDay(Sample.draft(reminder: Sample.reminder(days: []))),
    Self.dDay(Sample.draft(reminder: Sample.reminder(time: Sample.time(23, 59), days: [0]))),
    Self.dDay(Sample.draft(reminder: Sample.reminder(time: Sample.time(0, 0), days: [0, 30]))),
    Self.dDay(Sample.draft(reminder: .default)),
    Self.dDay(Sample.draft(countingStyle: .dPlus, reminder: .defaults(for: .dPlus))),
    Self.dDay(Sample.draft(reminder: Sample.reminder(days: [0, 2, 7, 30]))),
    Self.dDay(Sample.draft(reminder: Sample.reminder(days: [30]))),
    Self.dDay(Sample.draft(reminder: Sample.reminder(isEnabled: false, days: []))),
    // 범주마다 켜짐·날짜가 서로 다른 경우 (D-day 방식에서도 연·100일 단위 켜짐 그대로)
    Self.dDay(Sample.draft(reminder: Sample.reminder(
      days: [0, 2],
      dDay: false,
      anniversary: true,
      hundredDays: false,
      anniversaryDays: [7, 30],
      hundredDayDays: []
    ))),
    Self.dDay(Sample.draft(countingStyle: .dayOne, reminder: Sample.reminder(
      isEnabled: false,
      days: [],
      dDay: true,
      anniversary: false,
      hundredDays: true,
      anniversaryDays: [0],
      hundredDayDays: [2, 7, 30]
    ))),
    Self.dDay(Sample.draft(""), createdAt: Date(timeIntervalSince1970: 0), updatedAt: Date(timeIntervalSince1970: -1)),
    Self.dDay(Sample.draft(showsAge: true)),
    Self.dDay(Sample.draft(date: Sample.lunar(2025, 6, 15, leap: true), showsAge: true)),
  ]

  @Test("저장값으로 바꿨다가 다시 읽으면 같은 디데이다", arguments: Self.roundTripCases)
  func roundTrip(dDay: DDay) {
    let fields = DDayRecordMapping.fields(of: dDay)
    #expect(DDayRecordMapping.dDay(from: fields, folderIDs: [], timelineFilter: .all) == dDay)
  }

  @Test(
    "반복 방식과 세는 방식의 모든 조합이 왕복한다",
    arguments: RepeatRule.allCases,
    CountingStyle.allCases
  )
  func roundTripRules(repeatRule: RepeatRule, countingStyle: CountingStyle) {
    for date in [Sample.solar(2026, 3, 1), Sample.lunar(2025, 6, 1, leap: true)] {
      let dDay = Self.dDay(Sample.draft(date: date, repeatRule: repeatRule, countingStyle: countingStyle))
      let fields = DDayRecordMapping.fields(of: dDay)
      #expect(DDayRecordMapping.dDay(from: fields, folderIDs: [], timelineFilter: .all) == dDay)
    }
  }

  @Test("쓰기는 리터럴 저장 문자열을 쓴다 (V1 저장 형식 고정)")
  func storedStrings() {
    let solar = DDayRecordMapping.fields(of: Self.dDay(Sample.draft(date: Sample.solar(2026, 11, 26))))
    #expect(solar.dateKind == "solar")
    #expect(solar.dateIsLeapMonth == false)
    #expect((solar.dateYear, solar.dateMonth, solar.dateDay) == (2026, 11, 26))

    let lunar = DDayRecordMapping.fields(of: Self.dDay(Sample.draft(date: Sample.lunar(2025, 6, 15, leap: true))))
    #expect(lunar.dateKind == "lunar")
    #expect(lunar.dateIsLeapMonth == true)

    #expect(DDayRecordMapping.string(for: RepeatRule.none) == "none")
    #expect(DDayRecordMapping.string(for: RepeatRule.yearly) == "yearly")
    #expect(DDayRecordMapping.string(for: CountingStyle.dDay) == "dDay")
    #expect(DDayRecordMapping.string(for: CountingStyle.dPlus) == "dPlus")
    #expect(DDayRecordMapping.string(for: CountingStyle.dayOne) == "dayOne")
  }

  private static var validFields: DDayRecordFields {
    DDayRecordMapping.fields(of: dDay(Sample.draft(date: Sample.solar(2026, 11, 26))))
  }

  @Test("모르는 날짜 종류는 읽지 못한다", arguments: ["gregorian", "", "Solar"])
  func unknownDateKind(value: String) {
    var fields = Self.validFields
    fields.dateKind = value
    #expect(DDayRecordMapping.dDay(from: fields, folderIDs: [], timelineFilter: .all) == nil)
  }

  @Test("모르는 반복 방식은 읽지 못한다", arguments: ["Yearly", "monthly", ""])
  func unknownRepeatRule(value: String) {
    var fields = Self.validFields
    fields.repeatRule = value
    #expect(DDayRecordMapping.dDay(from: fields, folderIDs: [], timelineFilter: .all) == nil)
  }

  @Test("모르는 세는 방식은 읽지 못한다", arguments: ["DDay", "dplus", ""])
  func unknownCountingStyle(value: String) {
    var fields = Self.validFields
    fields.countingStyle = value
    #expect(DDayRecordMapping.dDay(from: fields, folderIDs: [], timelineFilter: .all) == nil)
  }

  @Test("없는 양력 날짜는 읽지 못한다", arguments: [(2025, 2, 29), (2026, 13, 1), (0, 1, 1)])
  func invalidSolarDate(year: Int, month: Int, day: Int) {
    var fields = Self.validFields
    (fields.dateYear, fields.dateMonth, fields.dateDay) = (year, month, day)
    #expect(DDayRecordMapping.dDay(from: fields, folderIDs: [], timelineFilter: .all) == nil)
  }

  @Test("양력인데 윤달 표시가 있으면 읽지 못한다")
  func solarWithLeapMonth() {
    var fields = Self.validFields
    fields.dateIsLeapMonth = true
    #expect(DDayRecordMapping.dDay(from: fields, folderIDs: [], timelineFilter: .all) == nil)
  }

  @Test("범위 밖 알림 시각은 읽지 못한다", arguments: [(24, 0), (12, 60), (-1, 0)])
  func invalidTime(hour: Int, minute: Int) {
    var fields = Self.validFields
    (fields.reminderHour, fields.reminderMinute) = (hour, minute)
    #expect(DDayRecordMapping.dDay(from: fields, folderIDs: [], timelineFilter: .all) == nil)
  }

  @Test("음력 표 밖 날짜도 그대로 읽는다 (쓰기가 만들 수 있는 값)", arguments: [(2051, 1, 1), (2026, 13, 1)])
  func lunarOutsideTable(year: Int, month: Int, day: Int) {
    var fields = Self.validFields
    fields.dateKind = "lunar"
    (fields.dateYear, fields.dateMonth, fields.dateDay) = (year, month, day)
    let dDay = DDayRecordMapping.dDay(from: fields, folderIDs: [], timelineFilter: .all)
    #expect(dDay?.schedule.date == Sample.lunar(year, month, day))
  }

  @Test("사진 id 와 썸네일이 둘 다 있을 때만 사진이다")
  func photoMapping() {
    let id = Sample.id(3)
    let thumbnail = Data([1, 2, 3])

    #expect(DDayRecordMapping.photo(id: id, thumbnail: thumbnail) == DDayPhoto(id: id, thumbnail: thumbnail))
    #expect(DDayRecordMapping.photo(id: id, thumbnail: nil) == nil)
    #expect(DDayRecordMapping.photo(id: nil, thumbnail: thumbnail) == nil)
    #expect(DDayRecordMapping.photo(id: nil, thumbnail: nil) == nil)
  }

  @Test("넘긴 사진이 읽은 디데이의 photo 가 된다")
  func dDayWithPhoto() {
    let photo = DDayPhoto(id: Sample.id(3), thumbnail: Data([1]))
    let fields = DDayRecordMapping.fields(of: Self.dDay(Sample.draft()))

    #expect(DDayRecordMapping.dDay(from: fields, photo: photo, folderIDs: [], timelineFilter: .all)?.photo == photo)
    #expect(DDayRecordMapping.dDay(from: fields, folderIDs: [], timelineFilter: .all)?.photo == nil)
  }

  @Test("fields 는 draft 의 folderID 를 그대로 옮긴다 (없는 폴더 id 도)")
  func fieldsCarryFolderID() {
    let draft = DDayDraft(title: "폴더", schedule: Sample.draft().schedule, folderID: Sample.id(9))
    let fields = DDayRecordMapping.fields(
      id: Sample.id(1),
      draft: draft,
      createdAt: Self.createdAt,
      updatedAt: Self.updatedAt
    )

    #expect(fields.folderID == Sample.id(9))
    #expect(DDayRecordMapping.fields(of: Self.dDay(Sample.draft())).folderID == nil)
  }

  @Test("folderID 는 읽을 수 있는 폴더 id 집합에 있을 때만 그대로, 아니면 미분류(nil)이고 행은 읽는다")
  func folderIDNormalization() {
    var fields = DDayRecordMapping.fields(of: Self.dDay(Sample.draft()))
    fields.folderID = Sample.id(9)

    let inBoth = DDayRecordMapping.dDay(from: fields, folderIDs: [Sample.id(9), Sample.id(10)], timelineFilter: .all)
    #expect(inBoth?.folderID == Sample.id(9))
    #expect(DDayRecordMapping.dDay(from: fields, folderIDs: [Sample.id(10)], timelineFilter: .all)?.folderID == nil)
    #expect(DDayRecordMapping.dDay(from: fields, folderIDs: [], timelineFilter: .all)?.folderID == nil)
    #expect(DDayRecordMapping.dDay(from: fields, folderIDs: [], timelineFilter: .all) != nil)

    fields.folderID = nil
    #expect(DDayRecordMapping.dDay(from: fields, folderIDs: [Sample.id(9)], timelineFilter: .all)?.folderID == nil)
  }

  @Test("나이 표시는 showsAge 에 그대로 쓰고 읽는다")
  func showsAgeMapping() {
    #expect(DDayRecordMapping.fields(of: Self.dDay(Sample.draft(showsAge: true))).showsAge == true)
    #expect(DDayRecordMapping.fields(of: Self.dDay(Sample.draft(showsAge: false))).showsAge == false)

    var fields = Self.validFields
    #expect(DDayRecordMapping.dDay(from: fields, folderIDs: [], timelineFilter: .all)?.showsAge == false)
    fields.showsAge = true
    #expect(DDayRecordMapping.dDay(from: fields, folderIDs: [], timelineFilter: .all)?.showsAge == true)
  }

  @Test("기념일 목록 보기는 넘긴 값 그대로 읽고, 편집 저장 필드(DDayRecordFields)에는 없다")
  func timelineFilterMapping() {
    for hundredDays in [false, true] {
      for anniversaries in [false, true] {
        let filter = DDayRecordMapping.timelineFilter(hundredDays: hundredDays, anniversaries: anniversaries)
        #expect(filter == DDayTimelineFilter(showsHundredDays: hundredDays, showsAnniversaries: anniversaries))
        let dDay = DDayRecordMapping.dDay(from: Self.validFields, folderIDs: [], timelineFilter: filter)
        #expect(dDay?.timelineFilter == filter)
      }
    }
    // 보기만 다른 두 디데이는 같은 저장 필드가 된다 (편집 저장이 보기를 덮지 않는다).
    let base = Self.dDay(Sample.draft())
    let filtered = DDay(
      id: base.id,
      title: base.title,
      schedule: base.schedule,
      reminder: base.reminder,
      createdAt: base.createdAt,
      updatedAt: base.updatedAt,
      timelineFilter: DDayTimelineFilter(showsHundredDays: false, showsAnniversaries: false)
    )
    #expect(DDayRecordMapping.fields(of: filtered) == DDayRecordMapping.fields(of: base))
  }
}
