import Core
import DDayStoreInterface
import DDayStoreTesting
import Foundation
import Testing
@testable import HomeFeature

/// `onShareDismissed` 를 부른 횟수.
@MainActor
private final class DismissCounter {
  var count = 0
  var isEmpty: Bool { self.count < 1 }
}

/// 상세 [공유]: 링크·미리보기 제목과 공유 시트 표시 이벤트.
@MainActor
struct DDayDetailModelShareTests {
  let clock = TestDayClock()
  private let dismissed = DismissCounter()

  /// 제목·날짜를 정한 디데이 (id 1).
  func dDay(
    title: String,
    date: DDayDate = HomeSample.solar(2026, 3, 1),
    repeatRule: RepeatRule = .none,
    countingStyle: CountingStyle = .dDay
  ) -> DDay {
    let createdAt = Date(timeIntervalSince1970: 10)
    return DDay(
      id: HomeSample.id(1),
      title: title,
      schedule: DDaySchedule(date: date, repeatRule: repeatRule, countingStyle: countingStyle),
      reminder: .default,
      createdAt: createdAt,
      updatedAt: createdAt,
      photo: HomeSample.photo(1),
      folderID: HomeSample.birthday.id,
      showsAge: true
    )
  }

  func makeModel(_ dDay: DDay) -> DDayDetailModel {
    let clock = self.clock
    let dismissed = self.dismissed
    return DDayDetailModel(
      dDay: dDay,
      folders: HomeSample.folders,
      store: DDayStoreClientFake(),
      today: { clock.day },
      onEditTapped: { _ in },
      onShareDismissed: { dismissed.count += 1 }
    )
  }

  // MARK: 링크

  @Test("공유 링크는 지금 디데이의 제목·스케줄만 담은 Core 링크와 같다 (사진·폴더·나이 표시는 담지 않는다)")
  func shareURLMatchesCoreLink() throws {
    let dDay = self.dDay(
      title: "  우리 100일 🎉 ",
      date: .lunar(LunarDate(year: 2023, month: 2, day: 15, isLeapMonth: true)),
      repeatRule: .yearly
    )
    let model = self.makeModel(dDay)

    let url = try #require(model.shareURL)
    #expect(url == DDayShareLink.url(for: DDayShareContent(title: "우리 100일 🎉", schedule: dDay.schedule)))
    #expect(
      DDayShareLink.read(url) == .valid(DDayShareContent(title: "우리 100일 🎉", schedule: dDay.schedule))
    )
    #expect(model.shareTitle == "우리 100일 🎉")
  }

  @Test("200자보다 긴 제목은 링크·미리보기 제목 모두 앞 200자만")
  func longTitleIsTruncated() throws {
    let title = String(repeating: "가", count: 250)
    let model = self.makeModel(self.dDay(title: title))

    let expected = String(repeating: "가", count: 200)
    #expect(model.shareTitle == expected)
    let url = try #require(model.shareURL)
    #expect(DDayShareLink.read(url) == .valid(DDayShareContent(title: expected, schedule: model.dDay.schedule)))
  }

  @Test("편집 저장으로 제목이 바뀌면 링크·미리보기 제목도 따라 바뀐다")
  func followsSavedTitle() throws {
    let model = self.makeModel(self.dDay(title: "처음"))
    let saved = self.dDay(title: "바뀐 제목", countingStyle: .dPlus)

    model.dDaySaved(saved)

    #expect(model.shareTitle == "바뀐 제목")
    let url = try #require(model.shareURL)
    #expect(DDayShareLink.read(url) == .valid(DDayShareContent(title: "바뀐 제목", schedule: saved.schedule)))
  }

  @Test(
    "앱이 스스로 거절할 링크면 공유 링크가 없다 (빈 제목, 지원 범위 밖 날짜)",
    arguments: [
      ("   ", HomeSample.solar(2026, 3, 1)),
      ("a", HomeSample.solar(1800, 1, 1)),
      ("a", HomeSample.solar(2051, 1, 1)),
      ("a", DDayDate.lunar(LunarDate(year: 2026, month: 6, day: 1, isLeapMonth: true))),
    ]
  )
  func noURLForRejectedLink(title: String, date: DDayDate) {
    let model = self.makeModel(self.dDay(title: title, date: date))

    #expect(model.shareURL == nil)
    model.shareButtonTapped()
    #expect(model.isSharePresented == false)
  }

  // MARK: 공유 시트 표시

  @Test("[공유] 를 누르면 공유 시트를 띄우고, 떠 있을 때 다시 누르면 무시한다")
  func shareButtonPresents() {
    let model = self.makeModel(self.dDay(title: "a"))
    #expect(model.isSharePresented == false)

    model.shareButtonTapped()
    #expect(model.isSharePresented == true)

    model.shareButtonTapped()
    #expect(model.isSharePresented == true)
    model.shareSheetDidDisappear()
    #expect(self.dismissed.count == 1)
  }

  @Test("지워진 뒤 [공유] 는 무시한다")
  func shareButtonIgnoredAfterRemoval() {
    let model = self.makeModel(self.dDay(title: "a"))
    model.dDayDeleted(id: model.dDay.id)

    model.shareButtonTapped()

    #expect(model.isSharePresented == false)
  }

  @Test("공유 시트 닫힘은 상태만 끄고 콜백을 부르지 않는다 (멱등)")
  func dismissedOnlyClearsState() {
    let model = self.makeModel(self.dDay(title: "a"))
    model.shareButtonTapped()

    model.shareSheetDismissed()
    #expect(model.isSharePresented == false)
    #expect(self.dismissed.isEmpty)

    model.shareSheetDismissed()
    #expect(model.isSharePresented == false)
    #expect(self.dismissed.isEmpty)
  }

  @Test("다 내려가면 띄운 회차마다 한 번만 콜백을 부른다")
  func didDisappearCallsBackOncePerPresentation() {
    let model = self.makeModel(self.dDay(title: "a"))
    model.shareButtonTapped()
    model.shareSheetDismissed()

    model.shareSheetDidDisappear()
    #expect(self.dismissed.count == 1)
    model.shareSheetDidDisappear()
    #expect(self.dismissed.count == 1)

    model.shareButtonTapped()
    model.shareSheetDismissed()
    model.shareSheetDidDisappear()
    #expect(self.dismissed.count == 2)
  }

  @Test("띄우지 않았으면(탭 없음·무시된 탭) 다 내려감에 콜백이 없다")
  func didDisappearWithoutPresentationHasNoCallback() {
    let model = self.makeModel(self.dDay(title: "a"))
    model.shareSheetDidDisappear()
    #expect(self.dismissed.isEmpty)

    let rejected = self.makeModel(self.dDay(title: " "))
    rejected.shareButtonTapped()
    rejected.shareSheetDidDisappear()
    #expect(self.dismissed.isEmpty)
  }

  @Test("닫힘 없이 다 내려감이 먼저 와도 상태를 끄고 콜백을 한 번 부른다")
  func didDisappearBeforeDismissed() {
    let model = self.makeModel(self.dDay(title: "a"))
    model.shareButtonTapped()

    model.shareSheetDidDisappear()
    #expect(model.isSharePresented == false)
    #expect(self.dismissed.count == 1)

    model.shareSheetDismissed()
    #expect(model.isSharePresented == false)
    #expect(self.dismissed.count == 1)
  }

  @Test("띄운 뒤 지워져도 닫힘·다 내려감은 받는다 (App 의 보류 처리가 막히지 않게)")
  func dismissalAfterRemoval() {
    let model = self.makeModel(self.dDay(title: "a"))
    model.shareButtonTapped()
    model.dDayDeleted(id: model.dDay.id)

    model.shareSheetDismissed()
    #expect(model.isSharePresented == false)
    model.shareSheetDidDisappear()
    #expect(self.dismissed.count == 1)
  }
}
