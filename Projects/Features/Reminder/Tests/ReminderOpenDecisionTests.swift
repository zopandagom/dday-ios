import Core
import DDayStoreInterface
import Foundation
import Testing
@testable import ReminderFeature

/// 알림 탭 열기 판단의 모든 경우 (판단 순서: 시트 → 홈 상태 → 디데이 유무 → 떠 있는 상세).
struct ReminderOpenDecisionTests {
  let exam = ReminderSample.exam
  let otherID = ReminderSample.id(2)

  func decide(
    sheet: Bool = false,
    home: ReminderOpenDecision.HomeState = .loaded,
    dDay: DDay?,
    detail: UUID? = nil
  ) -> ReminderOpenDecision {
    ReminderOpenDecision.decide(isSheetPresented: sheet, home: home, dDay: dDay, presentedDetailDDayID: detail)
  }

  @Test("시트가 떠 있으면 홈 상태·디데이·상세와 상관없이 무시", arguments: [
    ReminderOpenDecision.HomeState.loading,
    .loadFailed,
    .loaded,
  ])
  func sheetIgnores(home: ReminderOpenDecision.HomeState) {
    let dDay = home == .loaded ? self.exam : nil
    #expect(self.decide(sheet: true, home: home, dDay: dDay) == .ignore)
    #expect(self.decide(sheet: true, home: home, dDay: dDay, detail: self.otherID) == .ignore)
    #expect(self.decide(sheet: true, home: home, dDay: nil, detail: self.otherID) == .ignore)
  }

  @Test("시트 + 같은 디데이 상세도 무시")
  func sheetWithSameDetailIgnores() {
    #expect(self.decide(sheet: true, dDay: self.exam, detail: self.exam.id) == .ignore)
  }

  @Test("첫 실행 안내가 떠 있으면(isSheetPresented) 홈 불러오는 중인 콜드 스타트 탭도 보류하지 않고 무시")
  func onboardingCoverIgnoresColdStartTap() {
    // App 은 안내 덮개를 시트와 같은 Bool 로 넘긴다. 콜드 스타트 탭은 홈 불러오기가 끝나기 전에 온다.
    #expect(self.decide(sheet: true, home: .loading, dDay: nil) == .ignore)
  }

  @Test("홈 불러오는 중: 보류 (상세가 떠 있어도)")
  func loadingHolds() {
    #expect(self.decide(home: .loading, dDay: nil) == .hold)
    #expect(self.decide(home: .loading, dDay: nil, detail: self.otherID) == .hold)
  }

  @Test("홈 불러오기 실패: 무시 (상세가 떠 있어도)")
  func loadFailedIgnores() {
    #expect(self.decide(home: .loadFailed, dDay: nil) == .ignore)
    #expect(self.decide(home: .loadFailed, dDay: nil, detail: self.otherID) == .ignore)
  }

  @Test("불러옴 + 디데이 없음 + 상세 있음: 상세를 닫는다")
  func missingDDayClosesDetail() {
    #expect(self.decide(dDay: nil, detail: self.otherID) == .closeDetail)
  }

  @Test("불러옴 + 디데이 없음 + 상세 없음: 무시")
  func missingDDayWithoutDetailIgnores() {
    #expect(self.decide(dDay: nil) == .ignore)
  }

  @Test("불러옴 + 같은 디데이 상세: 그대로")
  func sameDetailKeeps() {
    #expect(self.decide(dDay: self.exam, detail: self.exam.id) == .keep)
  }

  @Test("불러옴 + 다른 디데이 상세: 이 디데이 상세로 바꾼다")
  func otherDetailReplaces() {
    #expect(self.decide(dDay: self.exam, detail: self.otherID) == .replaceDetail(self.exam))
  }

  @Test("불러옴 + 상세 없음: 이 디데이 상세를 연다")
  func noDetailPushes() {
    #expect(self.decide(dDay: self.exam) == .pushDetail(self.exam))
  }
}
