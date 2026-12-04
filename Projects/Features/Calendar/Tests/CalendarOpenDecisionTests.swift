import Testing
@testable import CalendarFeature

/// 달력 위젯 날짜 칸 탭 열기 판단의 모든 경우 (판단 순서: 시트 → 홈 상태 → 달력 유무 → 상세 유무).
struct CalendarOpenDecisionTests {
  private func decide(
    sheet: Bool = false,
    home: CalendarOpenDecision.HomeState = .loaded,
    calendar: Bool = false,
    detail: Bool = false
  ) -> CalendarOpenDecision {
    CalendarOpenDecision.decide(
      isSheetPresented: sheet,
      home: home,
      isCalendarPresented: calendar,
      isDetailPresented: detail
    )
  }

  @Test(
    "시트·첫 실행 안내가 떠 있으면 홈 상태·달력·상세와 상관없이 무시",
    arguments: [CalendarOpenDecision.HomeState.loading, .loadFailed, .loaded]
  )
  func sheetIgnores(home: CalendarOpenDecision.HomeState) {
    for calendar in [false, true] {
      for detail in [false, true] {
        #expect(self.decide(sheet: true, home: home, calendar: calendar, detail: detail) == .ignore)
      }
    }
  }

  @Test("홈 불러오는 중: 보류 (달력·상세가 떠 있어도)")
  func loadingHolds() {
    for calendar in [false, true] {
      for detail in [false, true] {
        #expect(self.decide(home: .loading, calendar: calendar, detail: detail) == .hold)
      }
    }
  }

  @Test("홈 불러오기 실패: 무시 (달력·상세가 떠 있어도)")
  func loadFailedIgnores() {
    for calendar in [false, true] {
      for detail in [false, true] {
        #expect(self.decide(home: .loadFailed, calendar: calendar, detail: detail) == .ignore)
      }
    }
  }

  @Test("불러옴 + 달력 있음: 위에 상세가 없으면 그 날 고르기, 있으면 상세를 닫고 고르기")
  func calendarPresented() {
    #expect(self.decide(calendar: true) == .select)
    #expect(self.decide(calendar: true, detail: true) == .closeDetailAndSelect)
  }

  @Test("불러옴 + 달력 없음: 상세가 없으면 달력 열기, 홈 위 상세가 있으면 상세를 닫고 열기")
  func calendarNotPresented() {
    #expect(self.decide() == .present)
    #expect(self.decide(detail: true) == .closeDetailAndPresent)
  }
}
