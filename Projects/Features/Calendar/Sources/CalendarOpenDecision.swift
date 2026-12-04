/// 달력 위젯의 날짜 칸 탭으로 받은 날을 어떻게 보일지 (순수 함수). App(`AppFlow`)이 돌려준 값대로 화면 상태만 바꾼다.
///
/// 판단 순서(앞이 우선): 시트·첫 실행 안내가 떠 있음 → `.ignore` / 홈 불러오는 중 → `.hold` / 홈 불러오기 실패 → `.ignore` /
/// 달력이 떠 있음 → 위에 상세가 있으면 `.closeDetailAndSelect`, 없으면 `.select` /
/// 달력이 없음 → 홈 위에 상세가 있으면 `.closeDetailAndPresent`, 없으면 `.present`.
/// 시트 집합은 알림 탭(`ReminderOpenDecision`)과 같다. 달력을 열 때 칩은 홈 칩 그대로다 (기존 [달력으로 보기]와 같다).
public enum CalendarOpenDecision: Equatable, Sendable {
  /// 홈 불러오기 상태.
  public enum HomeState: Equatable, Sendable {
    case loading
    case loadFailed
    case loaded
  }

  /// 아무것도 하지 않는다 (시트·첫 실행 안내·공유 시트가 떠 있음 / 홈 불러오기 실패).
  case ignore
  /// 홈이 불러오는 중: 날을 보류하고 불러오기가 끝나면 다시 판단한다.
  case hold
  /// 달력이 떠 있고 위에 상세가 없음: 그 날을 고른다 (`CalendarModel.dayRequested`).
  case select
  /// 달력 위에 상세가 떠 있음: 상세를 닫고 그 날을 고른다.
  case closeDetailAndSelect
  /// 달력도 상세도 없음: 그 날로 달력을 연다 (`CalendarModel` 의 `initialDay`).
  case present
  /// 홈 위에 상세가 떠 있음: 상세를 닫고 그 날로 달력을 연다.
  case closeDetailAndPresent

  /// - Parameters:
  ///   - isSheetPresented: 편집 시트, 폴더 관리 시트(폼 포함), 앱 정보 시트, 상세의 공유 시트 또는 첫 실행 안내(홈 위 덮개)가
  ///     떠 있음.
  ///   - home: 홈 불러오기 상태.
  ///   - isCalendarPresented: 달력 화면이 떠 있음.
  ///   - isDetailPresented: 상세 화면이 떠 있음 (달력이 떠 있으면 달력 위, 없으면 홈 위).
  public static func decide(
    isSheetPresented: Bool,
    home: HomeState,
    isCalendarPresented: Bool,
    isDetailPresented: Bool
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
    if isCalendarPresented {
      return isDetailPresented ? .closeDetailAndSelect : .select
    }
    return isDetailPresented ? .closeDetailAndPresent : .present
  }
}
