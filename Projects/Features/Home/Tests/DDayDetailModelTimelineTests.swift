import Core
import DDayStoreInterface
import DDayStoreTesting
import Foundation
import Testing
@testable import HomeFeature

/// 기념일 목록(`timeline`)의 만들기·덧붙이기·오늘 변경·편집 결과·지워진 뒤와, 목록 화면 push 상태·다시 스크롤 세대
/// (I4·I5·I6).
@MainActor
struct DDayDetailModelTimelineTests {
  let clock = TestDayClock()

  /// D+ 방식, 오늘(2026-11-26) 기준 1년 전 시작.
  let dPlus = HomeSample.dDay(1, HomeSample.solar(2025, 11, 26), countingStyle: .dPlus)
  /// 날짜를 구할 수 없는 음력 (2026 년에 윤6월이 없다).
  let unavailable = HomeSample.dDay(2, .lunar(LunarDate(year: 2026, month: 6, day: 1, isLeapMonth: true)))
  /// 반복 없는 D-day, 목표 2050-12-31 (첫 10년 묶음이 빈다).
  let farFuture = HomeSample.dDay(3, HomeSample.solar(2050, 12, 31))

  func makeModel(_ dDay: DDay) -> DDayDetailModel {
    let clock = self.clock
    return DDayDetailModel(
      dDay: dDay,
      store: DDayStoreClientFake(dDays: [dDay]),
      today: { clock.day },
      onEditTapped: { _ in }
    )
  }

  /// 편집 화면이 돌려준 것 같은 값: id·생성 시각·사진은 그대로, 제목·스케줄만 바꾼다.
  func edited(_ dDay: DDay, title: String? = nil, schedule: DDaySchedule? = nil) -> DDay {
    DDay(
      id: dDay.id,
      title: title ?? dDay.title,
      schedule: schedule ?? dDay.schedule,
      reminder: dDay.reminder,
      createdAt: dDay.createdAt,
      updatedAt: dDay.updatedAt.addingTimeInterval(1),
      photo: dDay.photo
    )
  }

  // MARK: init

  @Test("만들면 디데이 날짜부터 오늘 + 10년까지 목록이 있고 스크롤 목표는 오늘")
  func initBuildsTimeline() throws {
    let model = self.makeModel(self.dPlus)

    let timeline = try #require(model.timeline)
    #expect(timeline == DDayTimeline(schedule: self.dPlus.schedule, today: HomeSample.today, filter: .all))
    #expect(timeline.start == HomeSample.day(2025, 11, 26))
    #expect(timeline.today == HomeSample.today)
    #expect(model.timelineScrollTarget == HomeSample.today)
    #expect(model.isTimelinePresented == false)
    #expect(model.timelineScrollGeneration == 0)
    #expect(timeline.rows.first?.mark == .start)
    #expect(timeline.rows.contains { $0.day == HomeSample.today && $0.isToday })
  }

  @Test("날짜를 구할 수 없으면 목록도 스크롤 목표도 없다")
  func initUnavailableHasNoTimeline() {
    let model = self.makeModel(self.unavailable)

    #expect(model.timeline == nil)
    #expect(model.timelineScrollTarget == nil)
  }

  @Test("목표가 10년 넘게 먼 D-day 도 처음 목록에 목표일 행이 있다")
  func initFarFutureHasTargetRow() throws {
    let model = self.makeModel(self.farFuture)

    let timeline = try #require(model.timeline)
    #expect(timeline.rows.first?.isToday == true)
    #expect(timeline.rows.contains { $0.day == HomeSample.day(2050, 12, 31) && $0.mark == .target })
  }

  // MARK: timelineRowAppeared

  @Test("마지막 행이 나타나면 다음 10년 묶음을 한 번 덧붙인다")
  func lastRowAppendsOnce() throws {
    let model = self.makeModel(self.dPlus)
    let before = try #require(model.timeline)
    let last = try #require(before.rows.last)

    model.timelineRowAppeared(last.day)

    let after = try #require(model.timeline)
    #expect(after.end == before.end.adding(days: DDayTimeline.pageLength))
    #expect(after.rows.count > before.rows.count)
    #expect(Array(after.rows.prefix(before.rows.count)) == before.rows)

    // 같은 행이 다시 나타나도 덧붙인 뒤의 목록으로 판단해 그대로다.
    model.timelineRowAppeared(last.day)

    #expect(model.timeline == after)
  }

  @Test("첫 행이 나타나면 덧붙이지 않는다")
  func firstRowDoesNotAppend() throws {
    let model = self.makeModel(self.dPlus)
    let before = try #require(model.timeline)

    try model.timelineRowAppeared(#require(before.rows.first).day)

    #expect(model.timeline == before)
  }

  @Test("먼 미래 D-day 의 마지막 행이 나타나면 행이 늘어난다 (빈 묶음에서 멈추지 않는다)")
  func farFutureLastRowAppends() throws {
    let model = self.makeModel(self.farFuture)
    let before = try #require(model.timeline)

    try model.timelineRowAppeared(#require(before.rows.last).day)

    let after = try #require(model.timeline)
    #expect(after.rows.count > before.rows.count)
  }

  // MARK: 오늘 변경

  @Test("날짜가 바뀌면 오늘 행이 옮겨 가고 덧붙였던 끝은 그대로다")
  func calendarDayChangedMovesToday() throws {
    let model = self.makeModel(self.dPlus)
    try model.timelineRowAppeared(#require(model.timeline?.rows.last).day)
    let extendedEnd = try #require(model.timeline?.end)

    self.clock.day = HomeSample.day(2026, 11, 27)
    model.calendarDayChanged()

    let timeline = try #require(model.timeline)
    #expect(timeline.today == HomeSample.day(2026, 11, 27))
    #expect(model.timelineScrollTarget == HomeSample.day(2026, 11, 27))
    #expect(timeline.end == extendedEnd)
    #expect(timeline.rows.filter(\.isToday).map(\.day) == [HomeSample.day(2026, 11, 27)])
    #expect(timeline == DDayTimeline(
      schedule: self.dPlus.schedule,
      today: HomeSample.day(2026, 11, 27),
      filter: .all,
      extendingThrough: extendedEnd
    ))
  }

  @Test("날짜가 같으면 날짜 변경 알림에도 목록은 그대로다")
  func calendarDayChangedSameDayKeepsTimeline() throws {
    let model = self.makeModel(self.dPlus)
    try model.timelineRowAppeared(#require(model.timeline?.rows.last).day)
    let before = model.timeline

    model.calendarDayChanged()

    #expect(model.timeline == before)
  }

  @Test("앱 복귀 때 날짜가 바뀌었으면 날짜 변경과 같이 다시 만든다")
  func sceneBecameActiveRefreshesTimeline() throws {
    let model = self.makeModel(self.dPlus)
    let end = try #require(model.timeline?.end)

    self.clock.day = HomeSample.day(2026, 11, 28)
    model.sceneBecameActive()

    #expect(model.timeline == DDayTimeline(
      schedule: self.dPlus.schedule,
      today: HomeSample.day(2026, 11, 28),
      filter: .all,
      extendingThrough: end
    ))
  }

  // MARK: 편집 결과

  @Test("저장으로 날짜가 바뀌면 새 스케줄로 처음 범위부터 다시 만든다")
  func dDaySavedWithNewScheduleRebuilds() throws {
    let model = self.makeModel(self.dPlus)
    try model.timelineRowAppeared(#require(model.timeline?.rows.last).day)
    let saved = self.edited(
      self.dPlus,
      schedule: DDaySchedule(date: HomeSample.solar(2026, 10, 1), countingStyle: .dayOne)
    )

    model.dDaySaved(saved)

    #expect(model.timeline == DDayTimeline(schedule: saved.schedule, today: HomeSample.today, filter: .all))
    #expect(model.timeline?.start == HomeSample.day(2026, 10, 1))
  }

  @Test("저장으로 제목만 바뀌면 목록은 그대로다 (덧붙인 끝도 유지)")
  func dDaySavedTitleOnlyKeepsTimeline() throws {
    let model = self.makeModel(self.dPlus)
    try model.timelineRowAppeared(#require(model.timeline?.rows.last).day)
    let before = model.timeline
    let saved = self.edited(self.dPlus, title: "새 제목")

    model.dDaySaved(saved)

    #expect(model.timeline == before)
  }

  @Test("새로 저장하면 새 디데이 스케줄로 다시 만든다")
  func dDaySavedAsNewRebuilds() {
    let model = self.makeModel(self.dPlus)
    let replacement = HomeSample.dDay(4, HomeSample.solar(2026, 12, 25))

    model.dDaySavedAsNew(replacement, replacing: self.dPlus.id)

    #expect(model.timeline == DDayTimeline(schedule: replacement.schedule, today: HomeSample.today, filter: .all))
    #expect(model.timeline?.rows.first?.isToday == true)
  }

  @Test("저장으로 날짜를 구할 수 없게 되면 목록이 없어지고 떠 있던 목록 화면이 닫힌다 (I6)")
  func dDaySavedToUnavailableRemovesTimeline() {
    let model = self.makeModel(self.dPlus)
    model.timelineRowTapped()
    let saved = self.edited(self.dPlus, schedule: self.unavailable.schedule)

    model.dDaySaved(saved)

    #expect(model.timeline == nil)
    #expect(model.timelineScrollTarget == nil)
    #expect(model.isTimelinePresented == false)
    #expect(model.timelineScrollGeneration == 1)
  }

  // MARK: 지워진 뒤 (I4)

  @Test("지워진 뒤에는 행이 나타나거나 날짜가 바뀌어도 목록이 그대로다")
  func removedIgnoresTimelineEvents() throws {
    let model = self.makeModel(self.dPlus)
    let before = model.timeline
    model.dDayDeleted(id: self.dPlus.id)

    try model.timelineRowAppeared(#require(before?.rows.last).day)
    self.clock.day = HomeSample.day(2026, 11, 27)
    model.calendarDayChanged()
    model.sceneBecameActive()

    #expect(model.isRemoved)
    #expect(model.timeline == before)
  }
}

// MARK: 목록 화면 push

@MainActor
extension DDayDetailModelTimelineTests {
  @Test("[기념일] 행을 누르면 목록 화면이 뜨고, 다시 눌러도 그대로다")
  func timelineRowTappedPresents() {
    let model = self.makeModel(self.dPlus)

    model.timelineRowTapped()
    #expect(model.isTimelinePresented)

    model.timelineRowTapped()
    #expect(model.isTimelinePresented)
  }

  @Test("목록이 없으면(날짜를 구할 수 없음) 눌러도 뜨지 않는다")
  func timelineRowTappedWithoutTimelineIgnored() {
    let model = self.makeModel(self.unavailable)

    model.timelineRowTapped()

    #expect(model.isTimelinePresented == false)
  }

  @Test("지워진 뒤에는 눌러도 뜨지 않는다 (I4)")
  func timelineRowTappedAfterRemovedIgnored() {
    let model = self.makeModel(self.dPlus)
    model.dDayDeleted(id: self.dPlus.id)

    model.timelineRowTapped()

    #expect(model.isTimelinePresented == false)
  }

  @Test("목록 화면이 내려가면 꺼지고, 이미 꺼져 있으면 그대로다")
  func timelineDismissedHides() {
    let model = self.makeModel(self.dPlus)
    model.timelineRowTapped()

    model.timelineDismissed()
    #expect(model.isTimelinePresented == false)

    model.timelineDismissed()
    #expect(model.isTimelinePresented == false)
  }

  @Test("지워진 뒤에도 목록 화면이 내려간 것은 받는다 (I4 예외), 다른 값은 그대로다")
  func timelineDismissedAfterRemoved() {
    let model = self.makeModel(self.dPlus)
    model.timelineRowTapped()
    model.dDayDeleted(id: self.dPlus.id)
    let timeline = model.timeline
    let dDay = model.dDay

    #expect(model.isTimelinePresented)
    model.timelineDismissed()

    #expect(model.isRemoved)
    #expect(model.isTimelinePresented == false)
    #expect(model.timeline == timeline)
    #expect(model.dDay == dDay)
  }

  @Test("저장으로 스케줄이 바뀌어도 목록이 있으면 목록 화면은 떠 있는 그대로다")
  func dDaySavedKeepsPresentation() {
    let model = self.makeModel(self.dPlus)
    model.timelineRowTapped()

    model.dDaySaved(self.edited(
      self.dPlus,
      schedule: DDaySchedule(date: HomeSample.solar(2026, 10, 1), countingStyle: .dayOne)
    ))

    #expect(model.isTimelinePresented)
  }

  // MARK: 다시 스크롤 세대

  @Test("스케줄이 바뀐 저장마다 세대가 1 씩 늘고, 제목만 바뀐 저장으로는 그대로다")
  func dDaySavedBumpsGenerationOnScheduleChange() {
    let model = self.makeModel(self.dPlus)

    let first = self.edited(self.dPlus, schedule: DDaySchedule(date: HomeSample.solar(2026, 10, 1)))
    model.dDaySaved(first)
    #expect(model.timelineScrollGeneration == 1)

    let second = self.edited(first, schedule: DDaySchedule(date: HomeSample.solar(2026, 9, 1)))
    model.dDaySaved(second)
    #expect(model.timelineScrollGeneration == 2)

    model.dDaySaved(self.edited(second, title: "새 제목"))
    #expect(model.timelineScrollGeneration == 2)
  }

  @Test("새로 저장은 스케줄이 다르면 세대 +1, 같으면 그대로다")
  func dDaySavedAsNewGeneration() {
    let model = self.makeModel(self.dPlus)

    let same = HomeSample.dDay(4, self.dPlus.schedule.date, countingStyle: .dPlus)
    #expect(same.schedule == self.dPlus.schedule)
    model.dDaySavedAsNew(same, replacing: self.dPlus.id)
    #expect(model.timelineScrollGeneration == 0)

    let other = HomeSample.dDay(5, HomeSample.solar(2026, 12, 25))
    model.dDaySavedAsNew(other, replacing: same.id)
    #expect(model.timelineScrollGeneration == 1)
  }

  @Test("오늘이 바뀌어도(날짜 변경·앱 복귀) 세대와 목록 화면 상태는 그대로다")
  func todayChangeKeepsGeneration() {
    let model = self.makeModel(self.dPlus)
    model.timelineRowTapped()

    self.clock.day = HomeSample.day(2026, 11, 27)
    model.calendarDayChanged()
    self.clock.day = HomeSample.day(2026, 11, 28)
    model.sceneBecameActive()

    #expect(model.timeline?.today == HomeSample.day(2026, 11, 28))
    #expect(model.timelineScrollGeneration == 0)
    #expect(model.isTimelinePresented)
  }

  @Test("지워진 뒤 저장은 세대를 바꾸지 않는다")
  func removedSaveKeepsGeneration() {
    let model = self.makeModel(self.dPlus)
    model.timelineRowTapped()
    model.dDayDeleted(id: self.dPlus.id)

    model.dDaySaved(self.edited(self.dPlus, schedule: DDaySchedule(date: HomeSample.solar(2026, 10, 1))))

    #expect(model.timelineScrollGeneration == 0)
    #expect(model.isTimelinePresented)
  }
}
