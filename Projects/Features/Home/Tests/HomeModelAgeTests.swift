import Core
import DDayStoreInterface
import DDayStoreTesting
import Foundation
import Testing
@testable import HomeFeature

/// 카드 나이: 나이 표시를 켠 디데이만, 홈의 오늘로 구한다.
extension HomeModelTests {
  @Test("나이 표시를 켠 디데이만 카드에 오늘 기준 나이가 있다")
  func ageOnlyForShowsAge() async {
    let withAge = HomeSample.dDay(1, HomeSample.solar(2000, 3, 14), repeatRule: .yearly, showsAge: true)
    let off = HomeSample.dDay(2, HomeSample.solar(1990, 1, 1), repeatRule: .yearly)
    let model = self.makeModel(store: DDayStoreClientFake(dDays: [withAge, off]))

    await model.onAppear()

    // 오늘 2026-11-26: 2000-03-14 생은 세는 나이 27, 만 26
    #expect(model.content.items?.first { $0.id == withAge.id }?.age == DDayAge(countingAge: 27, fullAge: 26))
    #expect(model.content.items?.first { $0.id == off.id }?.age == nil)
  }

  @Test("날짜가 바뀌면 카드 나이를 다시 구한다")
  func ageRecomputedWhenDayChanges() async {
    // 오늘 2026-11-26, 생일 11-27 (내일)
    let dDay = HomeSample.dDay(1, HomeSample.solar(2000, 11, 27), repeatRule: .yearly, showsAge: true)
    let model = self.makeModel(store: DDayStoreClientFake(dDays: [dDay]))
    await model.onAppear()
    #expect(model.content.items?.first?.age == DDayAge(countingAge: 27, fullAge: 25))

    self.clock.day = HomeSample.day(2026, 11, 27)
    model.calendarDayChanged()

    #expect(model.content.items?.first?.age == DDayAge(countingAge: 27, fullAge: 26))
  }

  @Test("생일이 오늘 뒤거나 음력 표 범위 밖이면 나이 표시를 켜도 나이가 없다")
  func ageNilWhenUnavailable() async {
    let future = HomeSample.dDay(1, HomeSample.solar(2026, 11, 27), showsAge: true)
    let outside = HomeSample.dDay(
      2,
      .lunar(LunarDate(year: 1899, month: 1, day: 1, isLeapMonth: false)),
      showsAge: true
    )
    let model = self.makeModel(store: DDayStoreClientFake(dDays: [future, outside]))

    await model.onAppear()

    #expect(model.content.items?.count == 2)
    #expect(model.content.items?.allSatisfy { $0.age == nil } == true)
  }

  @Test("편집 저장으로 나이 표시를 켜면 다시 읽지 않고 카드에 나이가 생긴다")
  func ageAppearsAfterSaveWithoutFetch() async throws {
    let original = HomeSample.dDay(1, HomeSample.solar(2000, 3, 14), repeatRule: .yearly)
    let store = ControlledDDayStore()
    let model = self.makeModel(store: store)
    try await self.load(model, store, with: .success([original]))
    #expect(model.content.items?.first?.age == nil)

    let updated = HomeSample.dDay(1, HomeSample.solar(2000, 3, 14), repeatRule: .yearly, showsAge: true)
    model.dDaySaved(updated)

    #expect(model.content.items?.first?.age == DDayAge(countingAge: 27, fullAge: 26))
    #expect(store.fetchAllCallCount == 1)
  }
}
