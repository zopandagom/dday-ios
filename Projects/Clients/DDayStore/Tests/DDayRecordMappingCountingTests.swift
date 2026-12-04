import Core
import DDayStoreInterface
import Foundation
import Testing
@testable import DDayStoreImpl

/// D-day 당일 포함(`countingIncludesStartDay`) 매핑: 쓰기는 정규화된 값, 읽기는 D-day 가 아니면 행은 읽고 꺼짐.
struct DDayRecordMappingCountingTests {
  private static func dDay(_ draft: DDayDraft) -> DDay {
    DDay(
      id: Sample.id(1),
      title: draft.title,
      schedule: draft.schedule,
      reminder: draft.reminder,
      createdAt: Date(timeIntervalSince1970: 10),
      updatedAt: Date(timeIntervalSince1970: 20),
      showsAge: draft.showsAge
    )
  }

  @Test("쓰기: D-day 방식에서 켜면 필드가 true, 끄면 false")
  func writesDDayFlag() {
    let enabled = DDayRecordMapping.fields(of: Self.dDay(Sample.draft(includesStartDay: true)))
    #expect(enabled.countingIncludesStartDay == true)
    let disabled = DDayRecordMapping.fields(of: Self.dDay(Sample.draft()))
    #expect(disabled.countingIncludesStartDay == false)
  }

  @Test("쓰기: D+·1일째에 켜서 만든 draft 는 정규화돼 false", arguments: [CountingStyle.dPlus, .dayOne])
  func writesNormalizedFlag(style: CountingStyle) {
    let fields = DDayRecordMapping.fields(of: Self.dDay(Sample.draft(countingStyle: style, includesStartDay: true)))
    #expect(fields.countingIncludesStartDay == false)
  }

  @Test("읽기: D-day 행의 true 는 켜짐으로 읽는다")
  func readsDDayFlag() throws {
    var fields = DDayRecordMapping.fields(of: Self.dDay(Sample.draft()))
    fields.countingIncludesStartDay = true
    let dDay = try #require(DDayRecordMapping.dDay(from: fields, folderIDs: [], timelineFilter: .all))
    #expect(dDay.schedule.includesStartDay == true)
    #expect(dDay.schedule.countingStyle == .dDay)
  }

  @Test("읽기: D+·1일째 행에 true 가 있어도 행은 읽고 꺼짐으로 읽는다", arguments: ["dPlus", "dayOne"])
  func readsNonDDayRowAsOff(style: String) throws {
    var fields = DDayRecordMapping.fields(of: Self.dDay(Sample.draft()))
    fields.countingStyle = style
    fields.countingIncludesStartDay = true
    let dDay = try #require(DDayRecordMapping.dDay(from: fields, folderIDs: [], timelineFilter: .all))
    #expect(dDay.schedule.includesStartDay == false)
    #expect(DDayRecordMapping.string(for: dDay.schedule.countingStyle) == style)
  }

  @Test("왕복: fields(of:) → dDay(from:) 가 같은 디데이 (켜짐·꺼짐, 양력·음력, 반복 없음·매년)", arguments: [
    Sample.draft(date: Sample.solar(2025, 5, 1), includesStartDay: true),
    Sample.draft(date: Sample.lunar(2025, 6, 1, leap: true), repeatRule: .yearly, includesStartDay: true),
    Sample.draft(date: Sample.solar(2025, 5, 1)),
  ])
  func roundTrip(draft: DDayDraft) throws {
    let original = Self.dDay(draft)
    let fields = DDayRecordMapping.fields(of: original)
    let read = try #require(DDayRecordMapping.dDay(from: fields, folderIDs: [], timelineFilter: .all))
    #expect(read == original)
    #expect(DDayRecordMapping.fields(of: read) == fields)
  }
}
