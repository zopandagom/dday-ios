import Core
import DDayStoreInterface
import Foundation
import Testing
@testable import WidgetFeature

struct DDayWidgetContentBuilderTests {
  let today = WidgetSample.day(2026, 12, 4)
  let couple = WidgetSample.folders[2]
  let family = WidgetSample.folders[1]

  func content(_ dDays: [DDay], _ selection: DDayWidgetSelection, folders: [DDayFolder]? = nil) -> DDayWidgetContent {
    DDayWidgetContentBuilder.content(
      dDays: dDays,
      folders: folders ?? WidgetSample.folders,
      selection: selection,
      today: self.today
    )
  }

  func shownID(_ content: DDayWidgetContent) -> UUID? {
    guard case let .dDay(item) = content else { return nil }
    return item.dDay.id
  }

  @Test("자동 전체: 홈 순서의 맨 앞 (다가오는 중 남은 날이 가장 적은 것)")
  func automaticUpcoming() {
    let passed = WidgetSample.dDay(1, WidgetSample.day(2026, 11, 1))
    let later = WidgetSample.dDay(2, WidgetSample.day(2026, 12, 20))
    let sooner = WidgetSample.dDay(3, WidgetSample.day(2026, 12, 10))
    #expect(self.shownID(self.content([passed, later, sooner], .automatic(folderID: nil))) == sooner.id)
  }

  @Test("다가오는 디데이가 없으면 세는 중")
  func automaticCounting() {
    let passed = WidgetSample.dDay(1, WidgetSample.day(2026, 11, 1))
    let counting = WidgetSample.dDay(2, WidgetSample.day(2026, 10, 1), countingStyle: .dPlus)
    #expect(self.shownID(self.content([passed, counting], .automatic(folderID: nil))) == counting.id)
  }

  @Test("세는 중도 없으면 가장 최근에 지난 것")
  func automaticPassed() {
    let older = WidgetSample.dDay(1, WidgetSample.day(2026, 11, 1))
    let recent = WidgetSample.dDay(2, WidgetSample.day(2026, 11, 20))
    #expect(self.shownID(self.content([older, recent], .automatic(folderID: nil))) == recent.id)
  }

  @Test("모두 날짜 계산 불가면 그중 입력 순서 맨 앞, 카운트·다음 기념일·나이 없음")
  func automaticUnavailable() {
    let first = WidgetSample.unavailableDDay(1)
    let second = WidgetSample.unavailableDDay(2)
    let content = self.content([first, second], .automatic(folderID: nil))
    guard case let .dDay(item) = content else {
      Issue.record("디데이가 아님: \(content)")
      return
    }
    #expect(item.dDay.id == first.id)
    #expect(item.status.label == .unavailable)
    #expect(item.nextMilestone == nil)
    #expect(item.age == nil)
  }

  @Test("자동 + 폴더: 그 폴더의 디데이만 (다른 폴더의 더 가까운 디데이는 빼고)")
  func automaticFolder() {
    let inFamily = WidgetSample.dDay(1, WidgetSample.day(2026, 12, 10), folderID: self.family.id)
    let inCouple = WidgetSample.dDay(2, WidgetSample.day(2026, 12, 20), folderID: self.couple.id)
    let unfiled = WidgetSample.dDay(3, WidgetSample.day(2026, 12, 5))
    let content = self.content([inFamily, inCouple, unfiled], .automatic(folderID: self.couple.id))
    #expect(self.shownID(content) == inCouple.id)
  }

  @Test("자동 + 지워진 폴더: 전체로 본다")
  func automaticDeletedFolder() {
    let unfiled = WidgetSample.dDay(1, WidgetSample.day(2026, 12, 5))
    let inCouple = WidgetSample.dDay(2, WidgetSample.day(2026, 12, 20), folderID: self.couple.id)
    let content = self.content([unfiled, inCouple], .automatic(folderID: WidgetSample.id(999)))
    #expect(self.shownID(content) == unfiled.id)
  }

  @Test("빈 저장소는 noDDays, 고른 폴더만 비면 emptyFolder")
  func automaticEmpty() {
    #expect(self.content([], .automatic(folderID: nil)) == .noDDays)
    #expect(self.content([], .automatic(folderID: self.couple.id)) == .noDDays)
    let unfiled = WidgetSample.dDay(1, WidgetSample.day(2026, 12, 5))
    #expect(self.content([unfiled], .automatic(folderID: self.couple.id)) == .emptyFolder)
  }

  @Test("고르기: 안 고름 notChosen, 고른 것은 폴더와 무관하게, 지워졌으면 missing (자동으로 바꾸지 않음)")
  func specific() {
    let inFamily = WidgetSample.dDay(1, WidgetSample.day(2026, 12, 10), folderID: self.family.id)
    let unfiled = WidgetSample.dDay(2, WidgetSample.day(2026, 12, 5))
    #expect(self.content([inFamily, unfiled], .specific(nil)) == .notChosen)
    #expect(self.shownID(self.content([inFamily, unfiled], .specific(inFamily.id))) == inFamily.id)
    #expect(self.content([inFamily, unfiled], .specific(WidgetSample.id(999))) == .missing)
  }

  @Test("다음 기념일은 디데이의 기념일 보기를 따른다 (둘 다 끄면 없음)")
  func nextMilestoneFollowsFilter() {
    let all = WidgetSample.dDay(1, WidgetSample.day(2026, 11, 1), countingStyle: .dPlus)
    let none = WidgetSample.dDay(
      2,
      WidgetSample.day(2026, 11, 1),
      countingStyle: .dPlus,
      timelineFilter: DDayTimelineFilter(showsHundredDays: false, showsAnniversaries: false)
    )
    guard case let .dDay(withAll) = self.content([all], .specific(all.id)),
          case let .dDay(withNone) = self.content([none], .specific(none.id))
    else {
      Issue.record("디데이가 아님")
      return
    }
    let expected = DDayTimeline(schedule: all.schedule, today: self.today, filter: .all)?.highlight
    #expect(withAll.nextMilestone != nil)
    #expect(withAll.nextMilestone == expected)
    #expect(withNone.nextMilestone == nil)
  }

  @Test("나이는 나이 표시를 켠 디데이만")
  func ageOnlyWhenShown() {
    let shown = WidgetSample.dDay(1, WidgetSample.day(1990, 5, 5), repeatRule: .yearly, showsAge: true)
    let hidden = WidgetSample.dDay(2, WidgetSample.day(1990, 5, 5), repeatRule: .yearly)
    guard case let .dDay(withAge) = self.content([shown], .specific(shown.id)),
          case let .dDay(withoutAge) = self.content([hidden], .specific(hidden.id))
    else {
      Issue.record("디데이가 아님")
      return
    }
    #expect(withAge.age == DDayAge(countingAge: 37, fullAge: 36))
    #expect(withoutAge.age == nil)
  }

  @Test("폴더는 지금 목록에서 찾고, 목록에 없으면 nil (미분류)")
  func folderLookup() {
    let inCouple = WidgetSample.dDay(1, WidgetSample.day(2026, 12, 10), folderID: self.couple.id)
    let orphan = WidgetSample.dDay(2, WidgetSample.day(2026, 12, 10), folderID: WidgetSample.id(999))
    guard case let .dDay(found) = self.content([inCouple, orphan], .specific(inCouple.id)),
          case let .dDay(missing) = self.content([inCouple, orphan], .specific(orphan.id))
    else {
      Issue.record("디데이가 아님")
      return
    }
    #expect(found.folder == self.couple)
    #expect(missing.folder == nil)
    #expect(found.photo == nil)
  }
}
