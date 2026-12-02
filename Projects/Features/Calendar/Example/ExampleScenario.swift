import CalendarFeature
import Core
import DDayStoreInterface
import DDayStoreTesting
import Foundation

/// Example 의 "오늘". 2026-12-02 로 고정하고 "하루 넘기기" 버튼으로 하루씩 미룬다 (오늘 칸 옮김 확인).
/// App 이 하나를 소유하고, 모델의 `today` 클로저가 이 인스턴스를 잡는다.
@MainActor
final class ExampleClock {
  private(set) var offsetDays = 0
  private let base = CalendarDay(year: 2026, month: 12, day: 2) ?? CalendarDay(Date(), in: .autoupdatingCurrent)

  func today() -> CalendarDay {
    self.base.adding(days: self.offsetDays) ?? self.base
  }

  func advanceOneDay() {
    self.offsetDays += 1
  }
}

/// Example 앱에서 고르는 달력 상태 (개발용 문구라 String Catalog 밖).
/// 실행 인자 `-CalendarScenario <rawValue>` 로 바로 열 수 있다 (스크린샷용).
enum ExampleScenario: String, CaseIterable, Identifiable {
  case normal
  case empty
  case crowded
  case sameDay
  case lunarEdge

  var id: Self { self }

  var title: String {
    switch self {
    case .normal: "정상 (2026-12, 폴더 5개·디데이 8개)"
    case .empty: "디데이 없음 (빈 상태)"
    case .crowded: "한 날에 5개 (점 3개 제한)"
    case .sameDay: "같은 날 100일 단위·N주년 (2027-03-01 은 23주년 하나)"
    case .lunarEdge: "음력 표 범위 밖 (아무것도 안 보임)"
    }
  }

  var dDays: [DDay] {
    switch self {
    case .normal: ExampleSamples.normal
    case .empty: []
    case .crowded: ExampleSamples.crowded
    case .sameDay: [ExampleSamples.dDay(1, "오래된 연애", .solar(2004, 3, 1), style: .dPlus, folder: .couple)]
    case .lunarEdge:
      [
        ExampleSamples.dDay(
          1,
          "표 밖 음력",
          .lunar(LunarDate(year: 2051, month: 1, day: 1)),
          style: .dPlus,
          folder: .other
        ),
      ]
    }
  }

  var folders: [DDayFolder] {
    DDayStoreClientFake.defaultFolders
  }
}

/// 샘플 디데이 (직접 만든 값, 개인 데이터 아님).
enum ExampleSamples {
  /// 기본 폴더 (`DDayStoreClientFake.defaultFolders` 순서).
  enum Folder: Int {
    case birthday, family, couple, friend, other
  }

  /// - 크리스마스 (반복 없음 D-day 12/25)
  /// - 엄마 생일 (매년 양력 12/10), 윤일 친구 생일 (매년 2/29 → 2027-02-28)
  /// - 설날 (음력 매년 1/1 → 2027-02-07)
  /// - 우리 연애 (D+ 2024-03-25, 연·100일 단위 켬 → 2026-12-20 D+1000, 3/25 N주년)
  /// - 아기 태어난 날 (1일째 2026-08-25 → 오늘 2026-12-02 이 100일째)
  /// - 알림 끈 기념일 (D+ 2025-12-15, 연 단위 켬이지만 전체 알림 끔 → 2026-12-15 1주년 안 보임)
  /// - 미분류 약속 (반복 없음 D-day 오늘)
  static var normal: [DDay] {
    let silent = ReminderSettings(
      isEnabled: false,
      time: .defaultReminderTime,
      dDay: ReminderCategorySettings(enabledDaysBefore: [0]),
      anniversary: ReminderCategorySettings(enabledDaysBefore: [0]),
      hundredDays: ReminderCategorySettings(enabledDaysBefore: [0])
    )
    return [
      self.dDay(1, "크리스마스", .solar(2026, 12, 25), folder: .other),
      self.dDay(2, "엄마 생일", .solar(1970, 12, 10), repeatRule: .yearly, folder: .family),
      self.dDay(3, "윤일 친구 생일", .solar(2000, 2, 29), repeatRule: .yearly, folder: .friend),
      self.dDay(4, "설날", .lunar(LunarDate(year: 2020, month: 1, day: 1)), repeatRule: .yearly, folder: .family),
      self.dDay(5, "우리 연애", .solar(2024, 3, 25), style: .dPlus, folder: .couple),
      self.dDay(6, "아기 태어난 날", .solar(2026, 8, 25), style: .dayOne, folder: .birthday),
      self.dDay(7, "알림 끈 기념일", .solar(2025, 12, 15), style: .dPlus, folder: .friend, reminder: silent),
      self.dDay(8, "미분류 약속", .solar(2026, 12, 2), folder: nil),
    ]
  }

  /// 2026-12-02 에 디데이 5개 (폴더 모두 다름).
  static var crowded: [DDay] {
    [
      self.dDay(1, "생일 파티", .solar(2026, 12, 2), folder: .birthday),
      self.dDay(2, "가족 여행", .solar(2026, 12, 2), folder: .family),
      self.dDay(3, "데이트", .solar(2026, 12, 2), folder: .couple),
      self.dDay(4, "친구 만나기", .solar(2026, 12, 2), folder: .friend),
      self.dDay(5, "시험", .solar(2026, 12, 2), folder: .other),
    ]
  }

  static func dDay(
    _ number: Int,
    _ title: String,
    _ date: DDayDate,
    repeatRule: RepeatRule = .none,
    style: CountingStyle = .dDay,
    folder: Folder?,
    reminder: ReminderSettings? = nil
  ) -> DDay {
    let createdAt = Date(timeIntervalSince1970: TimeInterval(number * 10))
    return DDay(
      id: UUID(),
      title: title,
      schedule: DDaySchedule(date: date, repeatRule: repeatRule, countingStyle: style),
      reminder: reminder ?? .defaults(for: style),
      createdAt: createdAt,
      updatedAt: createdAt,
      folderID: folder.map { DDayStoreClientFake.defaultFolders[$0.rawValue].id }
    )
  }
}

extension DDayDate {
  /// 샘플용 양력 날짜. 없는 날짜면 1년 1월 1일 (샘플 값은 모두 있는 날짜).
  static func solar(_ year: Int, _ month: Int, _ day: Int) -> DDayDate {
    .solar(CalendarDay(year: year, month: month, day: day) ?? CalendarDay(Date(timeIntervalSince1970: 0), in: .gmt))
  }
}
