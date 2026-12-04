import Core
import DDayStoreInterface
import Foundation
import Testing
@testable import WidgetFeature

struct DDayWidgetPickerTests {
  let today = WidgetSample.day(2026, 12, 4)

  func text(_ resource: LocalizedStringResource, _ locale: Locale) -> String {
    WidgetText.localized(resource, locale: locale)
  }

  @Test("디데이 제안 순서는 오늘 기준 홈 순서 (폴더 무관)")
  func suggested() {
    let passed = WidgetSample.dDay(1, WidgetSample.day(2026, 11, 1))
    let later = WidgetSample.dDay(2, WidgetSample.day(2026, 12, 20), folderID: WidgetSample.folders[0].id)
    let sooner = WidgetSample.dDay(3, WidgetSample.day(2026, 12, 10))
    let suggested = DDayWidgetPicker.suggestedDDays([passed, later, sooner], today: self.today)
    #expect(suggested.map(\.id) == [sooner.id, later.id, passed.id])
  }

  @Test("id 로 찾기: 요청 순서대로, 없는 id 는 같은 id 의 missing, 중복은 처음 하나만")
  func pickedDDaysWithIDs() {
    let first = WidgetSample.dDay(1, self.today)
    let second = WidgetSample.dDay(2, self.today)
    let deleted = WidgetSample.id(999)
    let ids = [second.id, deleted, first.id, second.id, deleted]
    #expect(
      DDayWidgetPicker.pickedDDays(withIDs: ids, in: [first, second])
        == [.found(second), .missing(deleted), .found(first)]
    )
  }

  @Test("지워진 디데이를 고른 설정은 위젯에서 찾을 수 없음 (고르기 안 함이 아님)")
  func missingPickKeepsSelection() {
    let kept = WidgetSample.dDay(1, self.today)
    let deleted = WidgetSample.id(999)
    let picked = DDayWidgetPicker.pickedDDays(withIDs: [deleted], in: [kept])
    let selection = DDayWidgetSelection(isSpecific: true, folderID: nil, dDayID: picked.first?.id)
    let content = DDayWidgetContentBuilder.content(dDays: [kept], folders: [], selection: selection, today: self.today)
    #expect(content == .missing)
    #expect(self.text(DDayWidgetPicker.missingDDayTitle, WidgetSample.korean) == "디데이를 찾을 수 없어요")
    #expect(self.text(DDayWidgetPicker.missingDDayTitle, WidgetSample.english) == "D-Day Not Found")
  }

  @Test("폴더 id 로 찾기: 같은 규칙")
  func foldersWithIDs() {
    let folders = WidgetSample.folders
    let ids = [folders[3].id, WidgetSample.id(999), folders[0].id, folders[3].id]
    #expect(DDayWidgetPicker.folders(withIDs: ids, in: folders) == [folders[3], folders[0]])
  }

  @Test("폴더 이름: 기본 폴더는 앱 언어 기본 이름, 사용자 이름은 그대로 (카탈로그 키와 같아도)")
  func folderTitle() {
    let couple = WidgetSample.folders[2]
    #expect(self.text(DDayWidgetPicker.folderTitle(couple), WidgetSample.korean) == "연인")
    #expect(self.text(DDayWidgetPicker.folderTitle(couple), WidgetSample.english) == "Couple")
    let custom = DDayFolder(id: WidgetSample.id(50), name: .custom("우리 집"), color: .mint, icon: .house)
    #expect(self.text(DDayWidgetPicker.folderTitle(custom), WidgetSample.english) == "우리 집")
    let keyLike = DDayFolder(
      id: WidgetSample.id(51),
      name: .custom("widget.unavailable.openApp"),
      color: .mint,
      icon: .house
    )
    #expect(self.text(DDayWidgetPicker.folderTitle(keyLike), WidgetSample.korean) == "widget.unavailable.openApp")
  }

  @Test("디데이 제목은 그대로, 부제는 오늘 기준 카운트")
  func dDayTitleAndSubtitle() {
    let dDay = WidgetSample.dDay(1, WidgetSample.day(2026, 12, 7))
    #expect(self.text(DDayWidgetPicker.dDayTitle(dDay), WidgetSample.korean) == "디데이 1")
    #expect(self.text(DDayWidgetPicker.dDaySubtitle(dDay, today: self.today), WidgetSample.korean) == "D-3")
    let counting = WidgetSample.dDay(2, WidgetSample.day(2026, 12, 1), countingStyle: .dayOne)
    #expect(self.text(DDayWidgetPicker.dDaySubtitle(counting, today: self.today), WidgetSample.english) == "Day 4")
  }

  @Test(
    "설정 값 → 선택 네 조합 (고르기는 폴더를, 자동은 디데이를 버린다)",
    arguments: [
      (false, true, true, DDayWidgetSelection.automatic(folderID: WidgetSample.id(1))),
      (false, false, false, .automatic(folderID: nil)),
      (true, true, true, .specific(WidgetSample.id(2))),
      (true, false, false, .specific(nil)),
    ]
  )
  func selection(isSpecific: Bool, hasFolder: Bool, hasDDay: Bool, expected: DDayWidgetSelection) {
    let selection = DDayWidgetSelection(
      isSpecific: isSpecific,
      folderID: hasFolder ? WidgetSample.id(1) : nil,
      dDayID: hasDDay ? WidgetSample.id(2) : nil
    )
    #expect(selection == expected)
  }
}
