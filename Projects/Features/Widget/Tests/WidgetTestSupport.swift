import Core
import CoreGraphics
import DDayStoreInterface
import DDayStoreTesting
import Foundation
import ImageIO
import UniformTypeIdentifiers
@testable import WidgetFeature

/// 테스트 값 만들기. 테스트라 강제 언래핑을 쓴다.
enum WidgetSample {
  static let korean = Locale(identifier: "ko_KR")
  static let english = Locale(identifier: "en_US")
  static let seoul = TimeZone(identifier: "Asia/Seoul")!

  static func day(_ year: Int, _ month: Int, _ day: Int) -> CalendarDay {
    CalendarDay(year: year, month: month, day: day)!
  }

  static func month(_ year: Int, _ month: Int) -> CalendarMonth {
    CalendarMonth(year: year, month: month)!
  }

  static func id(_ number: Int) -> UUID {
    UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", number))!
  }

  /// 그 시간대에서 그 날 `hour` 시의 순간.
  static func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 0, in timeZone: TimeZone = seoul) -> Date {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = timeZone
    return calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
  }

  /// id 와 생성 시각이 `number` 로 정해지는 디데이 (번호가 작을수록 먼저 만든 것). 알림은 세는 방식 기본값.
  static func dDay(
    _ number: Int,
    _ date: DDayDate,
    repeatRule: RepeatRule = .none,
    countingStyle: CountingStyle = .dDay,
    reminder: ReminderSettings? = nil,
    folderID: UUID? = nil,
    photo: DDayPhoto? = nil,
    showsAge: Bool = false,
    timelineFilter: DDayTimelineFilter = .all
  ) -> DDay {
    let created = Date(timeIntervalSince1970: TimeInterval(number * 10))
    return DDay(
      id: self.id(number),
      title: "디데이 \(number)",
      schedule: DDaySchedule(date: date, repeatRule: repeatRule, countingStyle: countingStyle),
      reminder: reminder ?? .defaults(for: countingStyle),
      createdAt: created,
      updatedAt: created,
      photo: photo,
      folderID: folderID,
      showsAge: showsAge,
      timelineFilter: timelineFilter
    )
  }

  /// 양력 디데이.
  static func dDay(
    _ number: Int,
    _ day: CalendarDay,
    repeatRule: RepeatRule = .none,
    countingStyle: CountingStyle = .dDay,
    reminder: ReminderSettings? = nil,
    folderID: UUID? = nil,
    photo: DDayPhoto? = nil,
    showsAge: Bool = false,
    timelineFilter: DDayTimelineFilter = .all
  ) -> DDay {
    self.dDay(
      number,
      .solar(day),
      repeatRule: repeatRule,
      countingStyle: countingStyle,
      reminder: reminder,
      folderID: folderID,
      photo: photo,
      showsAge: showsAge,
      timelineFilter: timelineFilter
    )
  }

  /// 음력 표 범위 밖이라 날짜 계산 불가인 디데이.
  static func unavailableDDay(_ number: Int) -> DDay {
    self.dDay(number, .lunar(LunarDate(year: 1800, month: 1, day: 1)))
  }

  /// 전체·범주 켜짐을 정한 알림 설정.
  static func reminder(isEnabled: Bool = true, anniversary: Bool = true, hundredDays: Bool = true) -> ReminderSettings {
    let days: Set = [0, 2, 7]
    return ReminderSettings(
      isEnabled: isEnabled,
      time: .defaultReminderTime,
      dDay: ReminderCategorySettings(enabledDaysBefore: days),
      anniversary: ReminderCategorySettings(isEnabled: anniversary, enabledDaysBefore: days),
      hundredDays: ReminderCategorySettings(isEnabled: hundredDays, enabledDaysBefore: days)
    )
  }

  /// Fake 기본 폴더 (생일·가족·연인·친구·기타 순서).
  static let folders = DDayStoreClientFake.defaultFolders

  /// 단색 JPEG (가로 `width`, 세로 `height`).
  static func jpeg(width: Int, height: Int) -> Data {
    let context = CGContext(
      data: nil,
      width: width,
      height: height,
      bitsPerComponent: 8,
      bytesPerRow: 0,
      space: CGColorSpaceCreateDeviceRGB(),
      bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
    )!
    context.setFillColor(CGColor(red: 0.9, green: 0.6, blue: 0.7, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: width, height: height))
    let image = context.makeImage()!
    let data = NSMutableData()
    let destination = CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(destination, image, nil)
    CGImageDestinationFinalize(destination)
    return data as Data
  }

  /// 압축본 2000×1333·썸네일 400×267 사진을 가진 디데이와 그 압축본.
  static func photoDDay(_ number: Int, _ day: CalendarDay, folderID: UUID? = nil) -> (dDay: DDay, image: Data) {
    let photo = DDayPhoto(id: self.id(1000 + number), thumbnail: self.jpeg(width: 400, height: 267))
    return (self.dDay(number, day, folderID: folderID, photo: photo), self.jpeg(width: 2000, height: 1333))
  }
}
