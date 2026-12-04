import AppPreferencesInterface
import Core
import CoreGraphics
import DDayStoreInterface
import DDayStoreTesting
import Foundation
import ImageIO
import UniformTypeIdentifiers
import WidgetFeature

/// 디데이 위젯 시나리오 (개발용 문구라 String Catalog 밖). 오늘은 `ExampleClock.now`(2026-12-04 정오) 고정.
enum ExampleScenario: String, CaseIterable, Identifiable {
  case photoFull
  case photoThumbnail
  case folderNoPhoto
  case unfiled
  case counting
  case lunar
  case longTitle
  case emptyStore
  case emptyFolder
  case notChosen
  case missing
  case openApp
  case migrationFailed

  var id: Self { self }

  var title: String {
    switch self {
    case .photoFull: "사진 (압축본 줄임)"
    case .photoThumbnail: "사진 (썸네일 대체)"
    case .folderNoPhoto: "사진 없음 · 폴더 (나이)"
    case .unfiled: "사진 없음 · 미분류"
    case .counting: "D+ 세는 중 (다음 기념일)"
    case .lunar: "음력 디데이"
    case .longTitle: "긴 제목"
    case .emptyStore: "빈 저장소 (자동)"
    case .emptyFolder: "폴더 빈 (자동)"
    case .notChosen: "고르지 않음"
    case .missing: "지워짐"
    case .openApp: "열 수 없음 (앱 열기)"
    case .migrationFailed: "이전 실패"
    }
  }

  var selection: DDayWidgetSelection {
    switch self {
    case .emptyStore: .automatic(folderID: nil)
    case .emptyFolder: .automatic(folderID: ExampleData.couple.id)
    case .notChosen: .specific(nil)
    case .missing: .specific(UUID())
    default: .automatic(folderID: nil)
    }
  }

  /// 시나리오의 읽기 전용 저장소.
  func reader() -> any DDayStoreReader {
    switch self {
    case .openApp:
      return ExampleFailingReader(migrationFailed: false)
    case .migrationFailed:
      return ExampleFailingReader(migrationFailed: true)
    default:
      let dDays = self.photoDDay.map { [$0] } ?? self.plainDDays
      let photoImages = self.showsFullPhoto ? dDays
        .reduce(into: [UUID: Data]()) { $0[$1.id] = ExamplePhotos.full } : [:]
      return DDayStoreClientFake(dDays: dDays, photoImages: photoImages, folders: ExampleData.folders)
    }
  }

  /// 압축본이 있는 시나리오 (없으면 썸네일로 대신한다).
  private var showsFullPhoto: Bool {
    self == .photoFull || self == .longTitle
  }

  /// 사진이 붙은 디데이 하나 (사진 시나리오만).
  private var photoDDay: DDay? {
    switch self {
    case .photoFull:
      ExampleData.dDay(title: "우리 1주년", days: 12, folder: ExampleData.couple, photo: true)
    case .photoThumbnail:
      ExampleData.dDay(title: "제주 여행", days: 3, folder: ExampleData.friend, photo: true)
    case .longTitle:
      ExampleData.dDay(
        title: "아주 아주 긴 제목의 디데이가 위젯에서 어떻게 줄어드는지 보는 예시",
        days: 45,
        folder: ExampleData.family,
        photo: true
      )
    default:
      nil
    }
  }

  /// 사진 없는 시나리오의 디데이 (빈 저장소면 없음).
  private var plainDDays: [DDay] {
    switch self {
    case .folderNoPhoto:
      [ExampleData.birthday()]
    case .unfiled:
      [ExampleData.dDay(title: "기말고사", days: 0, folder: nil)]
    case .counting:
      [ExampleData.dDay(title: "우리 사귄 날", days: -275, folder: ExampleData.couple, style: .dPlus)]
    case .lunar:
      [ExampleData.lunar()]
    case .emptyFolder, .notChosen, .missing:
      [ExampleData.dDay(title: "가족 여행", days: 5, folder: ExampleData.family)]
    default:
      []
    }
  }
}

/// 달력 위젯 시나리오. 오늘이 든 달의 주 수가 다르고, 넘긴 달·범위 끝은 넘긴 달 기록(`monthRecord`)으로 연다.
enum ExampleCalendarScenario: String, CaseIterable, Identifiable {
  case fourWeeks
  case fiveWeeks
  case sixWeeks
  case manyDots
  case turnedMonth
  case lastMonth
  case unavailable

  var id: Self { self }

  var title: String {
    switch self {
    case .fourWeeks: "4주 달 (2026-02)"
    case .fiveWeeks: "5주 달 (2026-12)"
    case .sixWeeks: "6주 달 (2026-08)"
    case .manyDots: "점 3개 넘는 날 (2026-12-10)"
    case .turnedMonth: "넘긴 달 (2027-01, 오늘은 2026-12-04)"
    case .lastMonth: "범위 끝 (9999-12, 다음 숨김)"
    case .unavailable: "열 수 없음"
    }
  }

  /// 넘긴 달 기록 (오늘 넘김). 넘긴 달 시나리오 밖은 nil(이번 달).
  var monthRecord: CalendarWidgetMonthRecord? {
    let today = CalendarDay(self.now, in: .current)
    let month: CalendarMonth? = switch self {
    case .turnedMonth: CalendarMonth(year: 2027, month: 1)
    case .lastMonth: CalendarMonth(year: 9999, month: 12)
    default: nil
    }
    return month.map { CalendarWidgetMonthRecord(month: $0, turnedOn: today) }
  }

  /// 오늘 (정오).
  var now: Date {
    switch self {
    case .fourWeeks: ExampleClock.date(2026, 2, 10)
    case .sixWeeks: ExampleClock.date(2026, 8, 12)
    default: ExampleClock.now
    }
  }

  func reader() -> any DDayStoreReader {
    switch self {
    case .unavailable:
      return ExampleFailingReader(migrationFailed: false)
    case .manyDots:
      let dDays = ExampleData.folders.enumerated().map { offset, folder in
        ExampleData.dDay(title: "같은 날 \(offset + 1)", on: ExampleClock.day(2026, 12, 10), folder: folder)
      } + [
        ExampleData.dDay(title: "생일", on: ExampleClock.day(2026, 12, 24), folder: ExampleData.birthdayFolder),
        ExampleData.dDay(title: "미분류", on: ExampleClock.day(2026, 12, 24), folder: nil),
      ]
      return DDayStoreClientFake(dDays: dDays, folders: ExampleData.folders)
    case .lastMonth:
      return DDayStoreClientFake(dDays: [], folders: ExampleData.folders)
    case .fourWeeks, .fiveWeeks, .sixWeeks, .turnedMonth:
      // 보는 달(넘긴 달이면 2027-01)의 3·9·17일.
      let month = self.monthRecord?.month ?? CalendarMonth(containing: CalendarDay(self.now, in: .current))
      let dDays = [3, 9, 17].enumerated().map { offset, day in
        ExampleData.dDay(
          title: "디데이 \(offset + 1)",
          on: CalendarDay(year: month.year, month: month.month, day: day) ?? month.firstDay,
          folder: ExampleData.folders[offset]
        )
      }
      return DDayStoreClientFake(dDays: dDays, folders: ExampleData.folders)
    }
  }
}

/// 늘 `.loadFailed` 를 던지는 읽기 전용 저장소 (열 수 없음·이전 실패 흉내).
struct ExampleFailingReader: DDayStoreReader {
  let migrationFailed: Bool

  func fetchAllWithoutPhotos() async throws(DDayStoreError) -> [DDay] {
    throw .loadFailed
  }

  func fetchFolders() async throws(DDayStoreError) -> [DDayFolder] {
    throw .loadFailed
  }

  func fetchPhoto(id _: UUID) async throws(DDayStoreError) -> Data? {
    throw .loadFailed
  }

  func fetchThumbnail(id _: UUID) async throws(DDayStoreError) -> Data? {
    throw .loadFailed
  }

  func isMigrationFailed() async -> Bool {
    self.migrationFailed
  }
}

/// 고정한 오늘 (2026-12-04 정오, 기기 시간대).
enum ExampleClock {
  static let now = date(2026, 12, 4)

  static func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
    Calendar.current.date(from: DateComponents(year: year, month: month, day: day, hour: 12)) ?? Date()
  }

  static func day(_ year: Int, _ month: Int, _ day: Int) -> CalendarDay {
    CalendarDay(year: year, month: month, day: day) ?? CalendarDay(self.now, in: .current)
  }
}

/// 샘플 디데이·폴더 (직접 만든 값, 개인 데이터 없음).
enum ExampleData {
  static let folders = DDayStoreClientFake.defaultFolders
  static let birthdayFolder = folders[0]
  static let family = folders[1]
  static let couple = folders[2]
  static let friend = folders[3]

  /// 오늘부터 `days` 일 뒤(음수면 앞) 날짜의 디데이.
  static func dDay(
    title: String,
    days: Int,
    folder: DDayFolder?,
    photo: Bool = false,
    style: CountingStyle = .dDay
  ) -> DDay {
    let today = CalendarDay(ExampleClock.now, in: .current)
    return self.dDay(title: title, on: today.adding(days: days) ?? today, folder: folder, photo: photo, style: style)
  }

  static func dDay(
    title: String,
    on day: CalendarDay,
    folder: DDayFolder?,
    photo: Bool = false,
    style: CountingStyle = .dDay
  ) -> DDay {
    DDay(
      id: UUID(),
      title: title,
      schedule: DDaySchedule(date: .solar(day), countingStyle: style),
      reminder: .defaults(for: style),
      createdAt: Date(),
      updatedAt: Date(),
      photo: photo ? DDayPhoto(id: UUID(), thumbnail: ExamplePhotos.thumbnail) : nil,
      folderID: folder?.id
    )
  }

  /// 생일 폴더의 매년 반복 생일 (나이 표시).
  static func birthday() -> DDay {
    DDay(
      id: UUID(),
      title: "엄마 생신",
      schedule: DDaySchedule(date: .solar(ExampleClock.day(1975, 12, 20)), repeatRule: .yearly),
      reminder: .defaults(for: .dDay),
      createdAt: Date(),
      updatedAt: Date(),
      folderID: self.birthdayFolder.id,
      showsAge: true
    )
  }

  /// 음력 매년 반복 디데이.
  static func lunar() -> DDay {
    DDay(
      id: UUID(),
      title: "할머니 생신 (음력)",
      schedule: DDaySchedule(date: .lunar(LunarDate(year: 1950, month: 11, day: 20)), repeatRule: .yearly),
      reminder: .defaults(for: .dDay),
      createdAt: Date(),
      updatedAt: Date(),
      folderID: self.family.id
    )
  }
}

/// 직접 그린 샘플 사진 (압축본 1600×1067, 썸네일 400×267, JPEG).
enum ExamplePhotos {
  static let full = jpeg(width: 1600, height: 1067)
  static let thumbnail = jpeg(width: 400, height: 267)

  private static func jpeg(width: Int, height: Int) -> Data {
    guard let context = CGContext(
      data: nil,
      width: width,
      height: height,
      bitsPerComponent: 8,
      bytesPerRow: 0,
      space: CGColorSpaceCreateDeviceRGB(),
      bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
    ) else { return Data() }
    let colors = [
      CGColor(red: 0.98, green: 0.78, blue: 0.82, alpha: 1),
      CGColor(red: 0.62, green: 0.78, blue: 0.95, alpha: 1),
    ] as CFArray
    if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1]) {
      context.drawLinearGradient(
        gradient,
        start: .zero,
        end: CGPoint(x: width, y: height),
        options: []
      )
    }
    let unit = CGFloat(min(width, height))
    context.setFillColor(CGColor(red: 1, green: 0.95, blue: 0.7, alpha: 0.9))
    context.fillEllipse(in: CGRect(x: unit * 0.15, y: unit * 0.45, width: unit * 0.35, height: unit * 0.35))
    context.setFillColor(CGColor(red: 0.95, green: 0.5, blue: 0.6, alpha: 0.8))
    context.fillEllipse(in: CGRect(x: unit * 0.9, y: unit * 0.15, width: unit * 0.5, height: unit * 0.5))
    guard let image = context.makeImage() else { return Data() }
    let data = NSMutableData()
    guard let destination = CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil)
    else { return Data() }
    CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: 0.85] as CFDictionary)
    CGImageDestinationFinalize(destination)
    return data as Data
  }
}
