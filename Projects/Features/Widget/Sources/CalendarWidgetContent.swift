import AppPreferencesInterface
import Core
import DDayStoreInterface
import Foundation
import WidgetKit

/// 달력 위젯의 날짜 칸 하나.
public struct CalendarWidgetDay: Hashable, Sendable {
  public let day: CalendarDay
  public let isToday: Bool
  /// 그 날 항목의 폴더 색 (앱 달력과 같은 순서로 앞 3개, 미분류·목록에 없는 폴더는 `.cloud`).
  public let dots: [FolderColor]
  /// 그 날 항목 수 (점은 3개까지만 보이므로 VoiceOver 라벨용).
  public let entryCount: Int

  public init(day: CalendarDay, isToday: Bool, dots: [FolderColor], entryCount: Int) {
    self.day = day
    self.isToday = isToday
    self.dots = dots
    self.entryCount = entryCount
  }
}

/// 달력 위젯이 그릴 달 (보는 달, `CalendarWidgetPaging.displayedMonth`).
public struct CalendarWidgetContent: Hashable, Sendable {
  /// 보는 달.
  public let month: CalendarMonth
  /// 일요일 시작 7칸 주 4~6개. 앞뒤 달 칸은 nil (`CalendarMonthGrid` 와 같은 모양).
  public let weeks: [[CalendarWidgetDay?]]
  public let today: CalendarDay

  /// 머리줄 ◀ 를 보일지 (1년 1월이면 숨김).
  public var canShowPreviousMonth: Bool {
    CalendarWidgetPaging.canTurn(.previous, from: self.month, today: self.today)
  }

  /// 머리줄 ▶ 를 보일지 (9999년 12월이면 숨김).
  public var canShowNextMonth: Bool {
    CalendarWidgetPaging.canTurn(.next, from: self.month, today: self.today)
  }

  /// 보는 달이 이번 달 (제목이 버튼이 아니다).
  public var isShowingThisMonth: Bool {
    !CalendarWidgetPaging.canTurn(.thisMonth, from: self.month, today: self.today)
  }
}

/// 디데이·폴더 → 보는 달 그리드 (순수 함수).
public enum CalendarWidgetContentBuilder {
  /// 점 최대 개수 (앱 달력 칸과 같다).
  public static let maxDots = 3

  /// - `folderID` 가 nil 이거나 지금 `folders` 에 없으면(지워짐) 전체, 있으면 `dDay.folderID == folderID` 인 디데이만.
  /// - `month`(보는 달)의 그리드(`CalendarMonthGrid`). 오늘 표시는 그 달에 오늘이 있을 때만.
  /// - 날마다 `DDayCalendarRule.days` 를 모아 `DDayCalendarRule.isOrderedBefore` 순서로 앞 3개의 폴더 색
  ///   (앱 달력 `CalendarEntryBuilder` 와 같은 날짜·켜짐·순서 규칙).
  public static func content(
    dDays: [DDay],
    folders: [DDayFolder],
    folderID: UUID?,
    month: CalendarMonth,
    today: CalendarDay
  ) -> CalendarWidgetContent {
    let existingFolderID = folderID.flatMap { id in folders.contains { $0.id == id } ? id : nil }
    let candidates = existingFolderID.map { id in dDays.filter { $0.folderID == id } } ?? dDays
    let colorByFolderID = Dictionary(folders.map { ($0.id, $0.color) }, uniquingKeysWith: { first, _ in first })
    var marksByDay: [CalendarDay: [(dDay: DDay, mark: DDayCalendarMark)]] = [:]
    for dDay in candidates {
      for calendarDay in DDayCalendarRule.days(of: dDay, in: month.firstDay ... month.lastDay, today: today) {
        marksByDay[calendarDay.day, default: []].append((dDay: dDay, mark: calendarDay.mark))
      }
    }
    let weeks = CalendarMonthGrid(month: month).weeks.map { week in
      week.map { day in
        day.map { day in
          let marks = (marksByDay[day] ?? []).sorted(by: DDayCalendarRule.isOrderedBefore)
          return CalendarWidgetDay(
            day: day,
            isToday: day == today,
            dots: marks.prefix(self.maxDots).map { mark in
              mark.dDay.folderID.flatMap { colorByFolderID[$0] } ?? .cloud
            },
            entryCount: marks.count
          )
        }
      }
    }
    return CalendarWidgetContent(month: month, weeks: weeks, today: today)
  }
}

/// 달력 위젯이 보일 것.
public enum CalendarWidgetState: Hashable, Sendable {
  case calendar(CalendarWidgetContent)
  case unavailable(DDayWidgetContent.UnavailableReason)
}

/// 달력 위젯의 타임라인 항목.
public struct CalendarWidgetEntry: TimelineEntry, Sendable {
  public let date: Date
  /// 이 항목의 "오늘".
  public let day: CalendarDay
  public let state: CalendarWidgetState

  public init(date: Date, day: CalendarDay, state: CalendarWidgetState) {
    self.date = date
    self.day = day
    self.state = state
  }
}

/// 저장소에서 한 번 읽어 달력 위젯 항목들을 만든다. `DDayWidgetLoader` 와 같은 정책: `fetchAllWithoutPhotos` →
/// `fetchFolders`, 실패면 `isMigrationFailed()` 로 이유를 골라 항목 하나 + 15분 뒤 다시, 성공이면 지금 + 7번의 자정
/// 항목과 `.atEnd`. 항목마다 그 날을 오늘로, 보는 달은 `CalendarWidgetPaging.displayedMonth(record: monthRecord, today:)`
/// (넘긴 날이 그 항목의 오늘과 같을 때만 넘긴 달, 자정 항목은 이번 달). 사진은 읽지 않는다.
public enum CalendarWidgetLoader {
  public struct Result: Sendable {
    public let entries: [CalendarWidgetEntry]
    /// 다시 만들 시각. nil 이면 마지막 항목 뒤(.atEnd).
    public let reloadAfter: Date?
  }

  public static func load(
    reader: any DDayStoreReader,
    folderID: UUID?,
    monthRecord: CalendarWidgetMonthRecord?,
    now: Date,
    timeZone: TimeZone
  ) async -> Result {
    let dDays: [DDay]
    let folders: [DDayFolder]
    do throws(DDayStoreError) {
      dDays = try await reader.fetchAllWithoutPhotos()
      folders = try await reader.fetchFolders()
    } catch {
      let reason = await WidgetStoreFailure.reason(reader: reader)
      return Result(
        entries: [CalendarWidgetEntry(date: now, day: CalendarDay(now, in: timeZone), state: .unavailable(reason))],
        reloadAfter: DDayWidgetSchedule.retryDate(after: now)
      )
    }
    let entries = DDayWidgetSchedule.entryDates(now: now, timeZone: timeZone).map { date, day in
      CalendarWidgetEntry(
        date: date,
        day: day,
        state: .calendar(CalendarWidgetContentBuilder.content(
          dDays: dDays,
          folders: folders,
          folderID: folderID,
          month: CalendarWidgetPaging.displayedMonth(record: monthRecord, today: day),
          today: day
        ))
      )
    }
    return Result(entries: entries, reloadAfter: nil)
  }

  /// 위젯 갤러리·자리 표시용: 디데이 없는 이번 달 그리드 (저장소·넘긴 달 기록을 읽지 않는다).
  public static func placeholder(now: Date, timeZone: TimeZone) -> CalendarWidgetEntry {
    let today = CalendarDay(now, in: timeZone)
    return CalendarWidgetEntry(
      date: now,
      day: today,
      state: .calendar(CalendarWidgetContentBuilder.content(
        dDays: [],
        folders: [],
        folderID: nil,
        month: CalendarMonth(containing: today),
        today: today
      ))
    )
  }
}
