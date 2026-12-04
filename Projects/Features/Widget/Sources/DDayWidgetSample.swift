import Core
import DDayStoreInterface
import Foundation

/// 위젯 갤러리·자리 표시용 고정 샘플 (사진 없음, 제목은 카탈로그 문구, 연인 기본 폴더). 저장소를 읽지 않는다.
public enum DDayWidgetSample {
  /// 오늘부터 12일 뒤 D-day ("우리 1주년", D-12).
  public static func entry(now: Date, timeZone: TimeZone) -> DDayWidgetEntry {
    let today = CalendarDay(now, in: timeZone)
    let target = today.adding(days: 12) ?? today
    let dDay = DDay(
      id: self.dDayID,
      title: String(localized: WidgetText.sampleTitle),
      schedule: DDaySchedule(date: .solar(target)),
      reminder: .defaults(for: .dDay),
      createdAt: now,
      updatedAt: now,
      folderID: self.folder.id
    )
    return DDayWidgetEntry(
      date: now,
      day: today,
      content: .dDay(DDayWidgetItem(dDay: dDay, folders: [self.folder], today: today))
    )
  }

  static let dDayID = UUID(uuidString: "5A3B1E00-0000-4000-8000-000000000001") ?? UUID()

  static let folder = DDayFolder(
    id: UUID(uuidString: "5A3B1E00-0000-4000-8000-0000000000F1") ?? UUID(),
    name: .system(.couple),
    color: DefaultFolder.couple.color,
    icon: DefaultFolder.couple.icon
  )
}
