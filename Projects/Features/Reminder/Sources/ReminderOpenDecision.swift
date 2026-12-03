import DDayStoreInterface
import Foundation

/// 알림 탭으로 받은 디데이를 어떻게 보일지 (순수 함수). App(`AppFlow`)이 돌려준 값대로 화면 상태만 바꾼다.
///
/// 판단 순서(앞이 우선): 시트·첫 실행 안내가 떠 있음 → `.ignore` / 홈 불러오는 중 → `.hold` / 홈 불러오기 실패 → `.ignore` /
/// 디데이가 없음 → 상세가 떠 있으면 `.closeDetail`, 없으면 `.ignore` / 같은 디데이 상세 → `.keep` /
/// 다른 디데이 상세 → `.replaceDetail` / 그 밖 → `.pushDetail`.
/// 시트가 우선이라 홈을 불러오는 중에 연 추가 시트도 무시한다. 안내 중 콜드 스타트 탭도 보류하지 않고 무시한다.
/// 홈 칩 필터는 입력이 아니다.
public enum ReminderOpenDecision: Equatable, Sendable {
  /// 홈 불러오기 상태.
  public enum HomeState: Equatable, Sendable {
    case loading
    case loadFailed
    case loaded
  }

  /// 아무것도 하지 않는다 (시트·첫 실행 안내가 떠 있음 / 홈 불러오기 실패 / 디데이가 없고 상세도 없음).
  case ignore
  /// 홈이 불러오는 중: id 를 보류하고 불러오기가 끝나면 다시 판단한다.
  case hold
  /// 디데이가 없음(지워짐): 떠 있는 상세를 닫는다.
  case closeDetail
  /// 같은 디데이 상세가 떠 있음: 그대로.
  case keep
  /// 다른 디데이 상세가 떠 있음: 이 디데이 상세로 바꾼다.
  case replaceDetail(DDay)
  /// 상세가 없음: 이 디데이 상세를 연다.
  case pushDetail(DDay)

  /// - Parameters:
  ///   - isSheetPresented: 편집 시트, 폴더 관리 시트(폼 포함), 앱 정보 시트, 상세의 공유 시트 또는 첫 실행 안내(홈 위 덮개)가
  ///     떠 있음.
  ///   - home: 홈 불러오기 상태.
  ///   - dDay: 홈 목록에서 찾은 디데이 (필터 무관·삭제 중 제외. 불러오기 전·실패면 nil).
  ///   - presentedDetailDDayID: 떠 있는 상세가 보는 디데이 id (없으면 nil).
  public static func decide(
    isSheetPresented: Bool,
    home: HomeState,
    dDay: DDay?,
    presentedDetailDDayID: UUID?
  ) -> Self {
    if isSheetPresented {
      return .ignore
    }
    switch home {
    case .loading:
      return .hold
    case .loadFailed:
      return .ignore
    case .loaded:
      break
    }
    guard let dDay else {
      return presentedDetailDDayID == nil ? .ignore : .closeDetail
    }
    guard let presentedDetailDDayID else {
      return .pushDetail(dDay)
    }
    return presentedDetailDDayID == dDay.id ? .keep : .replaceDetail(dDay)
  }
}
