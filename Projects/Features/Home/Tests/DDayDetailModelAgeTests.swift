import Core
import DDayStoreInterface
import DDayStoreTesting
import Foundation
import Testing
@testable import HomeFeature

/// 상세 나이: 나이 표시를 켠 디데이만, 상세의 오늘로 구한다 (홈 카드와 같은 계산).
extension DDayDetailModelTests {
  @Test("나이 표시를 켠 디데이만 오늘 기준 나이가 있다")
  func ageOnlyForShowsAge() {
    let withAge = HomeSample.dDay(1, HomeSample.solar(2000, 3, 14), repeatRule: .yearly, showsAge: true)
    let off = HomeSample.dDay(2, HomeSample.solar(2000, 3, 14), repeatRule: .yearly)

    // 오늘 2026-11-26: 2000-03-14 생은 세는 나이 27, 만 26
    #expect(self.makeModel(withAge, store: DDayStoreClientFake()).age == DDayAge(countingAge: 27, fullAge: 26))
    #expect(self.makeModel(off, store: DDayStoreClientFake()).age == nil)
  }

  @Test("생일이 오늘 뒤면 나이 표시를 켜도 나이가 없다")
  func ageNilWhenFuture() {
    let future = HomeSample.dDay(1, HomeSample.solar(2026, 11, 27), showsAge: true)

    #expect(self.makeModel(future, store: DDayStoreClientFake()).age == nil)
  }

  @Test("날짜가 바뀌면 나이를 다시 구한다 (날짜 변경·앱 복귀)")
  func ageRecomputedWhenDayChanges() {
    // 오늘 2026-11-26, 생일 11-27 (내일)
    let dDay = HomeSample.dDay(1, HomeSample.solar(2000, 11, 27), repeatRule: .yearly, showsAge: true)
    let model = self.makeModel(dDay, store: DDayStoreClientFake())
    #expect(model.age == DDayAge(countingAge: 27, fullAge: 25))

    self.clock.day = HomeSample.day(2026, 11, 27)
    model.calendarDayChanged()
    #expect(model.age == DDayAge(countingAge: 27, fullAge: 26))

    self.clock.day = HomeSample.day(2027, 1, 1)
    model.sceneBecameActive()
    #expect(model.age == DDayAge(countingAge: 28, fullAge: 26))
  }

  @Test("편집 저장으로 나이 표시를 켜고 끄면 나이가 따라 바뀐다")
  func ageFollowsSavedShowsAge() {
    let original = HomeSample.dDay(1, HomeSample.solar(2000, 3, 14), repeatRule: .yearly)
    let model = self.makeModel(original, store: DDayStoreClientFake())
    #expect(model.age == nil)

    model.dDaySaved(HomeSample.dDay(1, HomeSample.solar(2000, 3, 14), repeatRule: .yearly, showsAge: true))
    #expect(model.age == DDayAge(countingAge: 27, fullAge: 26))

    model.dDaySaved(original)
    #expect(model.age == nil)
  }
}
