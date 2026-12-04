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

  /// 요청한 id 순서대로, 없는 id 는 빼고, 같은 id 가 여러 번이면 처음 하나만.
  public static func dDays(withIDs ids: [UUID], in dDays: [DDay]) -> [DDay] {
    self.values(withIDs: ids, in: dDays)
  }

  /// 폴더 제안 순서는 `fetchFolders` 순서 그대로. `dDays(withIDs:in:)` 와 같은 규칙의 폴더판.
  public static func folders(withIDs ids: [UUID], in folders: [DDayFolder]) -> [DDayFolder] {
    self.values(withIDs: ids, in: folders)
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

  /// 디데이 부제: 오늘 기준 카운트 문구 ("D-3", "D-DAY", "11일째").
  public static func dDaySubtitle(_ dDay: DDay, today: CalendarDay) -> LocalizedStringResource {
    WidgetText.count(DDayStatus(schedule: dDay.schedule, today: today).label)
  }

  /// 문자열을 그대로 보이는 문구. 키는 "%@" 이고 값은 인자라 사용자 입력이 카탈로그 키와 같아도 바뀌지 않는다.
  private static func verbatim(_ text: String) -> LocalizedStringResource {
    LocalizedStringResource("\(text)")
  }

  private static func values<Value: Identifiable>(withIDs ids: [UUID], in values: [Value]) -> [Value]
    where Value.ID == UUID
  {
    let byID = Dictionary(values.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    var seen: Set<UUID> = []
    return ids.compactMap { id in
      guard seen.insert(id).inserted else { return nil }
      return byID[id]
    }
  }
}
