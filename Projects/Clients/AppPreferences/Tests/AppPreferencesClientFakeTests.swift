import AppPreferencesInterface
import AppPreferencesTesting
import Core
import Testing

struct AppPreferencesClientFakeTests {
  @Test("기본은 안내를 끝내지 않음, 남긴 횟수 0")
  func defaultState() {
    let fake = AppPreferencesClientFake()
    #expect(!fake.hasCompletedOnboarding())
    #expect(fake.markCount == 0)
  }

  @Test("init 에서 끝냄으로 둘 수 있다")
  func initiallyCompleted() {
    let fake = AppPreferencesClientFake(isOnboardingCompleted: true)
    #expect(fake.hasCompletedOnboarding())
    #expect(fake.markCount == 0)
  }

  @Test("남기면 true 가 되고 부른 횟수를 센다")
  func markCompleted() {
    let fake = AppPreferencesClientFake()
    fake.markOnboardingCompleted()
    #expect(fake.hasCompletedOnboarding())
    #expect(fake.markCount == 1)
    fake.markOnboardingCompleted()
    #expect(fake.hasCompletedOnboarding())
    #expect(fake.markCount == 2)
  }

  @Test("음력 보기 기본은 꺼짐, 남긴 횟수 0·마지막 값 없음")
  func lunarDefaultState() {
    let fake = AppPreferencesClientFake()
    #expect(!fake.showsLunarInCalendar())
    #expect(fake.setShowsLunarCount == 0)
    #expect(fake.lastSetShowsLunar == nil)
  }

  @Test("init 에서 음력 보기를 켬으로 둘 수 있다")
  func lunarInitiallyOn() {
    let fake = AppPreferencesClientFake(showsLunarInCalendar: true)
    #expect(fake.showsLunarInCalendar())
    #expect(fake.setShowsLunarCount == 0)
  }

  @Test("음력 보기를 남기면 값이 바뀌고 횟수·마지막 값을 기록한다")
  func setShowsLunar() {
    let fake = AppPreferencesClientFake()
    fake.setShowsLunarInCalendar(true)
    #expect(fake.showsLunarInCalendar())
    #expect(fake.setShowsLunarCount == 1)
    #expect(fake.lastSetShowsLunar == true)
    fake.setShowsLunarInCalendar(false)
    #expect(!fake.showsLunarInCalendar())
    #expect(fake.setShowsLunarCount == 2)
    #expect(fake.lastSetShowsLunar == false)
  }

  @Test("음력 보기와 안내 표시는 서로 독립이다")
  func lunarIndependentOfOnboarding() {
    let fake = AppPreferencesClientFake()
    fake.setShowsLunarInCalendar(true)
    #expect(!fake.hasCompletedOnboarding())
    fake.markOnboardingCompleted()
    #expect(fake.showsLunarInCalendar())
  }

  @Test("달력 위젯 기록: init 값을 읽고, 쓴 값을 순서대로 남긴다 (nil = 지움)")
  func calendarWidgetMonth() throws {
    let first = try CalendarWidgetMonthRecord(
      month: #require(CalendarMonth(year: 2027, month: 1)),
      turnedOn: #require(CalendarDay(year: 2026, month: 12, day: 4))
    )
    let second = try CalendarWidgetMonthRecord(
      month: #require(CalendarMonth(year: 2027, month: 2)),
      turnedOn: #require(CalendarDay(year: 2026, month: 12, day: 4))
    )
    #expect(AppPreferencesClientFake().calendarWidgetMonth() == nil)
    let fake = AppPreferencesClientFake(calendarWidgetMonth: first)
    #expect(fake.calendarWidgetMonth() == first)
    #expect(fake.calendarWidgetMonthWrites.isEmpty)
    fake.setCalendarWidgetMonth(second)
    fake.setCalendarWidgetMonth(nil)
    #expect(fake.calendarWidgetMonth() == nil)
    #expect(fake.calendarWidgetMonthWrites == [second, nil])
  }
}
