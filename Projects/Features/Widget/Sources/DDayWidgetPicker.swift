import Core
import DDayStoreInterface
import DesignSystem
import Foundation

/// 위젯 설정 화면(AppIntent 질의)의 규칙. 확장 타깃의 Query 는 이것만 부르고 규칙을 갖지 않는다.
public enum DDayWidgetPicker {
  /// 디데이 제안 순서: 오늘 기준 홈 목록 순서(`DDayListOrder.entries`), 폴더 무관.
  public static func suggestedDDays(_ dDays: [DDay], today: CalendarDay) -> [DDay] {
    DDayListOrder.entries(dDays, today: today, schedule: \.schedule).map(\.item)
  }

  /// 설정에 저장된 디데이 id 하나를 다시 읽은 결과.
  public enum PickedDDay: Hashable, Sendable {
    /// 저장소에 있음.
    case found(DDay)
    /// 지워짐. 같은 id 로 자리를 지켜, 위젯이 고르기 안 함(`.notChosen`)이 아니라 `.missing` 을 보이게 한다
    /// (WidgetKit 은 타임라인을 만들 때 설정의 디데이를 이 질의로 다시 읽고, 빠진 id 는 nil 로 넘긴다).
    case missing(UUID)

    public var id: UUID {
      switch self {
      case let .found(dDay): dDay.id
      case let .missing(id): id
      }
    }
  }

  /// 요청한 id 순서대로, 같은 id 가 여러 번이면 처음 하나만. 없는 id 도 빼지 않고 `.missing` 으로 돌려준다.
  public static func pickedDDays(withIDs ids: [UUID], in dDays: [DDay]) -> [PickedDDay] {
    let byID = Dictionary(dDays.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    return self.uniqued(ids).map { id in byID[id].map(PickedDDay.found) ?? .missing(id) }
  }

  /// 폴더 제안 순서는 `fetchFolders` 순서 그대로. 요청한 id 순서대로, 없는 id 는 빼고
  /// (nil → 전체: `DDayWidgetContentBuilder` 자동 규칙, PRODUCT §2 "위젯" 행의 "고른 폴더가 지금 없으면 전체로 보고"),
  /// 같은 id 가 여러 번이면 처음 하나만.
  public static func folders(withIDs ids: [UUID], in folders: [DDayFolder]) -> [DDayFolder] {
    let byID = Dictionary(folders.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    return self.uniqued(ids).compactMap { byID[$0] }
  }

  /// 폴더 표시 이름: 기본 폴더는 `FolderText.defaultName`(카탈로그, 앱 언어), 사용자 이름은 문자열 그대로
  /// (보간이라 카탈로그 키로 찾지 않는다). `FolderName.text` 는 `Text` 라 쓰지 않는다.
  public static func folderTitle(_ folder: DDayFolder) -> LocalizedStringResource {
    switch folder.name {
    case let .system(defaultFolder): FolderText.defaultName(defaultFolder)
    case let .custom(name): self.verbatim(name)
    }
  }

  /// 디데이 표시 제목 (사용자 입력 그대로).
  public static func dDayTitle(_ dDay: DDay) -> LocalizedStringResource {
    self.verbatim(dDay.title)
  }

  /// 지워진 디데이의 표시 제목 (위젯 문구와 같은 "디데이를 찾을 수 없어요"). 부제는 없다.
  public static var missingDDayTitle: LocalizedStringResource {
    WidgetText.missingTitle
  }

  /// 디데이 부제: 오늘 기준 카운트 문구 ("D-3", "D-DAY", "11일째").
  public static func dDaySubtitle(_ dDay: DDay, today: CalendarDay) -> LocalizedStringResource {
    WidgetText.count(DDayStatus(schedule: dDay.schedule, today: today).label)
  }

  /// 문자열을 그대로 보이는 문구. 키는 "%@" 이고 값은 인자라 사용자 입력이 카탈로그 키와 같아도 바뀌지 않는다.
  private static func verbatim(_ text: String) -> LocalizedStringResource {
    LocalizedStringResource("\(text)")
  }

  private static func uniqued(_ ids: [UUID]) -> [UUID] {
    var seen: Set<UUID> = []
    return ids.filter { seen.insert($0).inserted }
  }
}
