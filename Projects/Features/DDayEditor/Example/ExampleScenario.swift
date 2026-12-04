import Core
import DDayEditorFeature
import DDayStoreInterface
import DDayStoreTesting
import Foundation
import PhotoInterface
import PhotoTesting

/// 시나리오의 편집 모드·저장소·사진 클라이언트. `fake` 는 저장된 디데이 수를 보여 주는 데 쓴다.
/// 사진은 Fake 선택 버튼(`PhotoPickerButtonFake`)의 메뉴로 고른다 (가로·세로 샘플, 읽기 실패).
/// `folders` 는 App 이 홈의 폴더 목록을 넘기는 것처럼 편집 화면에 넘길 목록이고 (기본: 기본 폴더 5개, Fake 에도 같은 목록),
/// `defaultFolderID` 는 홈 [+]·달력 [이 날 추가]에서 고른 칩(추가 모드의 처음 폴더)이다. `isNotificationDenied` 는 App 이 넘기는 알림 권한 거부 여부다.
struct ExampleSetup {
  let mode: DDayEditorMode
  let store: any DDayStoreClient
  let fake: DDayStoreClientFake
  var photoClient: any PhotoClient = PhotoClientFake()
  var folders: [DDayFolder] = DDayStoreClientFake.defaultFolders
  var defaultFolderID: UUID?
  var isNotificationDenied = false
  /// 받은 공유 링크의 내용 (App 이 링크를 받아 추가 편집을 열 때 넘긴다).
  var sharedContent: DDayShareContent?
}

/// Example 앱에서 고르는 편집 화면 상태 (설계 §8.3).
enum ExampleScenario: String, CaseIterable, Identifiable {
  case addEmptyTitle
  case addInFolder
  case editWithFolder
  case editFolderMissing
  case noFolders
  case editSolarYearly
  case editLunarLeap
  case lunarBoundary
  case dPlusReminder
  case pastDDay
  case editDDayIncludesStartDay
  case saveFailed
  case alreadyDeleted
  case deleteFailed
  case slowStore
  case unsupportedDate
  case editWithPhoto
  case photoDecodeFailed
  case photoTooLarge
  case photoRenderFailed
  case slowPhoto
  case alreadyDeletedWithPhoto
  case notificationDenied
  case sharedLink

  var id: Self { self }

  var title: String {
    switch self {
    case .addEmptyTitle: "추가 (빈 제목 검증)"
    case .addInFolder: "추가 (홈 '가족' 칩에서 열림)"
    case .editWithFolder: "수정 (연인 폴더)"
    case .editFolderMissing: "수정 (원래 폴더가 목록에 없음 → 미분류)"
    case .noFolders: "폴더 없음 (섹션 숨김)"
    case .editSolarYearly: "수정 (양력·매년)"
    case .editLunarLeap: "수정 (음력 윤달)"
    case .lunarBoundary: "음력 경계 (2050-11-10)"
    case .dPlusReminder: "D+ 연·100일 단위 알림"
    case .pastDDay: "지난 디데이 (디데이 알림 숨김)"
    case .editDDayIncludesStartDay: "수정 (D-day·당일을 1일로)"
    case .saveFailed: "저장 실패 (한 번)"
    case .alreadyDeleted: "이미 지워진 디데이"
    case .deleteFailed: "삭제 실패"
    case .slowStore: "느린 저장소 (중복 탭)"
    case .unsupportedDate: "지원 안 되는 저장 날짜 (음력 2026 윤6-1)"
    case .editWithPhoto: "수정 (사진 있음: 바꾸기·지우기)"
    case .photoDecodeFailed: "사진 디코딩 실패 (한 번)"
    case .photoTooLarge: "사진 너무 큼 (한 번)"
    case .photoRenderFailed: "사진 만들기 실패 (한 번, 다시 시도)"
    case .slowPhoto: "느린 사진 처리 (3초: 불러오기 취소·편집 취소)"
    case .alreadyDeletedWithPhoto: "이미 지워진 디데이 (사진 있음)"
    case .notificationDenied: "알림 권한 거부 (안내·설정 열기)"
    case .sharedLink: "링크로 받은 디데이 (음력 윤달·매년)"
    }
  }

  /// 이 시나리오의 편집 모드와 저장소.
  func makeSetup() -> ExampleSetup {
    switch self {
    case .addEmptyTitle:
      let fake = ExampleSamples.fake()
      return ExampleSetup(mode: .add, store: fake, fake: fake)
    case .addInFolder, .editWithFolder, .editFolderMissing, .noFolders, .editSolarYearly, .sharedLink:
      return self.makeFolderSetup() ?? Self.editing(ExampleSamples.birthday)
    case .editLunarLeap:
      return Self.editing(ExampleSamples.dDay(
        "윤달 기념일",
        .lunar(LunarDate(year: 2025, month: 6, day: 29, isLeapMonth: true))
      ))
    case .lunarBoundary:
      return Self.editing(ExampleSamples.dDay("먼 미래", .lunar(LunarDate(year: 2050, month: 11, day: 10))))
    case .dPlusReminder, .pastDDay, .editDDayIncludesStartDay:
      return self.makeCountingSetup() ?? Self.editing(ExampleSamples.birthday)
    case .saveFailed, .alreadyDeleted, .deleteFailed, .slowStore:
      return self.makeStoreFailureSetup() ?? Self.editing(ExampleSamples.birthday)
    case .unsupportedDate:
      return Self.editing(ExampleSamples.dDay(
        "윤달 기념일",
        .lunar(LunarDate(year: 2026, month: 6, day: 1, isLeapMonth: true))
      ))
    case .editWithPhoto, .photoDecodeFailed, .photoTooLarge, .photoRenderFailed, .slowPhoto, .alreadyDeletedWithPhoto:
      return self.makePhotoSetup() ?? Self.editingWithPhoto()
    case .notificationDenied:
      // 알림 켠 디데이 수정: 알림 섹션 footer 에 거부 안내·[설정 열기]. 알림을 끄면 안내가 사라진다.
      var setup = Self.editing(ExampleSamples.birthday)
      setup.isNotificationDenied = true
      return setup
    }
  }

  /// 세는 방식·지난 날 시나리오의 편집 모드·저장소. 이 시나리오가 아니면 nil.
  private func makeCountingSetup() -> ExampleSetup? {
    switch self {
    case .dPlusReminder:
      // [지난 날]·Toggle 꺼짐. 켜면 1일째(.dayOne)로 저장된다.
      Self.editing(ExampleSamples.dDay(
        "우리 만난 날",
        .solar(CalendarDay(year: 2025, month: 5, day: 1) ?? ExampleSamples.fallbackDay),
        countingStyle: .dPlus,
        reminder: ReminderSettings.defaults(for: .dPlus)
      ))
    case .pastDDay:
      // 반복 없는 지난 D-day: 디데이 알림이 숨고 연·100일 단위만 보인다 (값은 남는다).
      Self.editing(ExampleSamples.dDay(
        "지난 시험",
        .solar(CalendarDay(year: 2025, month: 5, day: 1) ?? ExampleSamples.fallbackDay)
      ))
    case .editDDayIncludesStartDay:
      // 당일 포함을 켜 저장한 D-day·매년: Toggle 켜짐. [지난 날]로 바꾸면 Toggle 이 [시작일을 1일로 세기]로 켜진 채
      // 이어지고(저장은 1일째), 끄면 D+ 다.
      // 반복을 "반복 없음"으로 바꾸면 footer 에 "지난 뒤 다음 날이 D+2" 문장이 붙는다.
      Self.editing(ExampleSamples.dDay(
        "사귄 날",
        .solar(CalendarDay(year: 2025, month: 5, day: 1) ?? ExampleSamples.fallbackDay),
        repeatRule: .yearly,
        includesStartDay: true
      ))
    default:
      nil
    }
  }

  /// 폴더 시나리오(받은 링크의 미분류 시작 포함)의 편집 모드·저장소·폴더 목록. 폴더 시나리오가 아니면 nil.
  private func makeFolderSetup() -> ExampleSetup? {
    switch self {
    case .addInFolder:
      let fake = ExampleSamples.fake()
      var setup = ExampleSetup(mode: .add, store: fake, fake: fake)
      setup.defaultFolderID = ExampleSamples.folderID(.family)
      return setup
    case .editWithFolder:
      return Self.editing(ExampleSamples.dDay(
        "우리 만난 날",
        .solar(CalendarDay(year: 2025, month: 5, day: 1) ?? ExampleSamples.fallbackDay),
        countingStyle: .dPlus,
        folderID: ExampleSamples.folderID(.couple)
      ))
    case .editFolderMissing:
      // 열린 사이 지워진 폴더: 미분류로 보이고, 건드리지 않고 저장하면 원래 id 를 보내 저장소가 미분류로 정규화.
      return Self.editing(ExampleSamples.dDay(
        "지워진 폴더의 디데이",
        .solar(CalendarDay(year: 2027, month: 1, day: 1) ?? ExampleSamples.fallbackDay),
        folderID: UUID()
      ))
    case .noFolders:
      // 홈 불러오기 전·실패에 연 추가 화면: 폴더 목록이 비어 섹션이 없고 미분류로 저장한다.
      let fake = DDayStoreClientFake()
      var setup = ExampleSetup(mode: .add, store: fake, fake: fake)
      setup.folders = []
      return setup
    case .sharedLink:
      // 받은 링크: 안내 줄, 받은 값이 채워지고 폴더는 미분류, 바로 [취소] 하면 확인 없이 닫힌다.
      let fake = ExampleSamples.fake()
      var setup = ExampleSetup(mode: .add, store: fake, fake: fake)
      setup.sharedContent = DDayShareContent(title: "우리 윤달 기념일", schedule: DDaySchedule(
        date: .lunar(LunarDate(year: 2023, month: 2, day: 15, isLeapMonth: true)),
        repeatRule: .yearly
      ))
      return setup
    default:
      return nil
    }
  }

  /// 저장소 실패·지연 시나리오의 편집 모드와 저장소. 그런 시나리오가 아니면 nil.
  private func makeStoreFailureSetup() -> ExampleSetup? {
    switch self {
    case .saveFailed:
      let setup = Self.editing(ExampleSamples.birthday)
      setup.fake.failNextCall(with: .saveFailed)
      return setup
    case .alreadyDeleted:
      let fake = ExampleSamples.fake()
      return ExampleSetup(mode: .edit(ExampleSamples.birthday), store: fake, fake: fake)
    case .deleteFailed:
      let fake = ExampleSamples.fake(dDays: [ExampleSamples.birthday])
      return ExampleSetup(mode: .edit(ExampleSamples.birthday), store: DeleteFailingStore(base: fake), fake: fake)
    case .slowStore:
      let fake = ExampleSamples.fake(dDays: [ExampleSamples.birthday])
      return ExampleSetup(mode: .edit(ExampleSamples.birthday), store: SlowStore(base: fake), fake: fake)
    default:
      return nil
    }
  }

  /// 사진 시나리오의 편집 모드와 저장소. 사진 시나리오가 아니면 nil.
  private func makePhotoSetup() -> ExampleSetup? {
    switch self {
    case .editWithPhoto:
      return Self.editingWithPhoto()
    case .photoDecodeFailed:
      return Self.adding(failingLoad: .decodeFailed)
    case .photoTooLarge:
      return Self.adding(failingLoad: .tooLarge)
    case .photoRenderFailed:
      let photoClient = PhotoClientFake()
      photoClient.failNextRender(with: .renderFailed)
      let fake = ExampleSamples.fake()
      return ExampleSetup(mode: .add, store: fake, fake: fake, photoClient: photoClient)
    case .slowPhoto:
      var setup = Self.editingWithPhoto()
      setup.photoClient = PhotoClientFake(delay: .seconds(3))
      return setup
    case .alreadyDeletedWithPhoto:
      let fake = ExampleSamples.fake()
      return ExampleSetup(mode: .edit(ExampleSamples.birthdayWithPhoto), store: fake, fake: fake)
    default:
      return nil
    }
  }

  /// Preview 용 모델 (결과는 버린다).
  @MainActor
  func makePreviewModel() -> DDayEditorModel {
    let setup = self.makeSetup()
    return DDayEditorModel(
      mode: setup.mode,
      store: setup.store,
      photoClient: setup.photoClient,
      today: CalendarDay(Date(), in: .autoupdatingCurrent),
      sharedContent: setup.sharedContent,
      folders: setup.folders,
      defaultFolderID: setup.defaultFolderID,
      isNotificationDenied: setup.isNotificationDenied,
      onFinished: { _ in }
    )
  }

  private static func editing(_ dDay: DDay) -> ExampleSetup {
    let fake = ExampleSamples.fake(dDays: [dDay])
    return ExampleSetup(mode: .edit(dDay), store: fake, fake: fake)
  }

  /// 사진 있는 디데이와 그 압축본이 든 Fake.
  private static func editingWithPhoto() -> ExampleSetup {
    let dDay = ExampleSamples.birthdayWithPhoto
    let fake = ExampleSamples.fake(dDays: [dDay], photoImages: [dDay.id: ExampleSamples.cardPhoto.image])
    return ExampleSetup(mode: .edit(dDay), store: fake, fake: fake)
  }

  /// 다음 불러오기 한 번이 `error` 로 실패하는 추가 화면.
  private static func adding(failingLoad error: PhotoError) -> ExampleSetup {
    let photoClient = PhotoClientFake()
    photoClient.failNextLoad(with: error)
    let fake = ExampleSamples.fake()
    return ExampleSetup(mode: .add, store: fake, fake: fake, photoClient: photoClient)
  }
}

enum ExampleSamples {
  static let fallbackDay = CalendarDay(Date(), in: .autoupdatingCurrent)

  /// 기본 폴더 5개가 있는(열고 난 뒤의) Fake 저장소.
  static func fake(dDays: [DDay] = [], photoImages: [UUID: Data] = [:]) -> DDayStoreClientFake {
    DDayStoreClientFake(dDays: dDays, photoImages: photoImages, folders: DDayStoreClientFake.defaultFolders)
  }

  /// Fake 기본 폴더의 id.
  static func folderID(_ folder: DefaultFolder) -> UUID? {
    DDayStoreClientFake.defaultFolders.first { $0.name == .system(folder) }?.id
  }

  static let birthday = ExampleSamples.dDay(
    "엄마 생일",
    .solar(CalendarDay(year: 2027, month: 3, day: 14) ?? ExampleSamples.fallbackDay),
    repeatRule: .yearly,
    // 디데이 알림 30일 전·7일 전·당일 켜짐, 2일 전 꺼짐: 저장값이 기본값과 다르게 보이도록.
    // 매년 반복이라 연 단위는 숨고, 100일 단위는 꺼져 보인다.
    reminder: ReminderSettings(
      time: .defaultReminderTime,
      dDay: ReminderCategorySettings(enabledDaysBefore: [0, 7, 30]),
      anniversary: ReminderCategorySettings(isEnabled: false, enabledDaysBefore: [0, 2, 7]),
      hundredDays: ReminderCategorySettings(isEnabled: false, enabledDaysBefore: [0, 2, 7])
    )
  )

  /// 직접 만든 샘플 사진 (개인 데이터 아님).
  static let cardPhoto = PhotoSamples.cardPhoto(seed: 1)

  static let birthdayWithPhoto = ExampleSamples.dDay(
    "엄마 생일",
    .solar(CalendarDay(year: 2027, month: 3, day: 14) ?? ExampleSamples.fallbackDay),
    repeatRule: .yearly,
    photo: DDayPhoto(id: UUID(), thumbnail: ExampleSamples.cardPhoto.thumbnail),
    showsAge: true
  )

  static func dDay(
    _ title: String,
    _ date: DDayDate,
    repeatRule: RepeatRule = .none,
    countingStyle: CountingStyle = .dDay,
    reminder: ReminderSettings = .default,
    photo: DDayPhoto? = nil,
    folderID: UUID? = nil,
    showsAge: Bool = false,
    includesStartDay: Bool = false
  ) -> DDay {
    let createdAt = Date(timeIntervalSince1970: 0)
    return DDay(
      id: UUID(),
      title: title,
      schedule: DDaySchedule(
        date: date,
        repeatRule: repeatRule,
        countingStyle: countingStyle,
        includesStartDay: includesStartDay
      ),
      reminder: reminder,
      createdAt: createdAt,
      updatedAt: createdAt,
      photo: photo,
      folderID: folderID,
      showsAge: showsAge
    )
  }
}
