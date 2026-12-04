import Core
import CoreGraphics
import DDayStoreInterface
import Foundation

/// 위젯이 무엇을 보일지 (AppIntent 설정을 Feature 값으로 옮긴 것. 확장 타깃이 만든다).
public enum DDayWidgetSelection: Hashable, Sendable {
  /// 홈 목록 순서의 맨 앞 디데이. `folderID` nil = 전체(미분류 포함).
  case automatic(folderID: UUID?)
  /// 사용자가 고른 디데이 (폴더 무관). nil = 아직 안 고름.
  case specific(UUID?)

  /// AppIntent 값 → 선택 (확장 타깃이 부른다). 고르기면 `folderID` 를 버리고, 자동이면 `dDayID` 를 버린다.
  public init(isSpecific: Bool, folderID: UUID?, dDayID: UUID?) {
    self = isSpecific ? .specific(dDayID) : .automatic(folderID: folderID)
  }
}

/// 위젯에 그릴 사진 (로더가 줄여 디코딩해 둔 것. View 는 디코딩하지 않는다).
public struct DDayWidgetPhoto: Hashable, Sendable {
  /// 어디서 왔는지: 압축본을 줄임 / 썸네일로 대체.
  public enum Source: Hashable, Sendable {
    case full
    case thumbnail
  }

  public let image: CGImage
  public let source: Source

  public init(image: CGImage, source: Source) {
    self.image = image
    self.source = source
  }
}

/// 한 디데이를 보일 값 (그 항목 날짜의 오늘 기준).
public struct DDayWidgetItem: Hashable, Sendable {
  /// `fetchAllWithoutPhotos` 값이라 `dDay.photo` 는 nil 이다.
  public let dDay: DDay
  /// 지금 폴더 목록에서 찾은 폴더. 없거나 목록에 없으면 nil (미분류).
  public let folder: DDayFolder?
  /// 카운트·날짜·그룹.
  public let status: DDayStatus
  /// 다음 기념일 (`DDayTimeline(schedule:today:filter: dDay.timelineFilter)?.highlight`, 상세 [기념일] 요약과 같다).
  /// 날짜 계산 불가면 nil.
  public let nextMilestone: DDayTimelineRow?
  /// 나이 표시를 켠 디데이의 나이. 꺼져 있거나 날짜 계산 불가면 nil.
  public let age: DDayAge?
  /// 로더가 채운다. nil = 사진 없음·못 읽음·잠금 화면·첫 디데이가 아닌 항목 → 폴더 배경.
  public let photo: DDayWidgetPhoto?

  public init(
    dDay: DDay,
    folder: DDayFolder?,
    status: DDayStatus,
    nextMilestone: DDayTimelineRow?,
    age: DDayAge?,
    photo: DDayWidgetPhoto?
  ) {
    self.dDay = dDay
    self.folder = folder
    self.status = status
    self.nextMilestone = nextMilestone
    self.age = age
    self.photo = photo
  }

  /// `today` 기준으로 상태·다음 기념일·나이를 구한다 (사진 없음). 폴더는 `folders` 에서 `dDay.folderID` 로 찾는다.
  public init(dDay: DDay, folders: [DDayFolder], today: CalendarDay) {
    let status = DDayStatus(schedule: dDay.schedule, today: today)
    let isAvailable = status.group != .unavailable
    self.init(
      dDay: dDay,
      folder: dDay.folderID.flatMap { id in folders.first { $0.id == id } },
      status: status,
      nextMilestone: isAvailable
        ? DDayTimeline(schedule: dDay.schedule, today: today, filter: dDay.timelineFilter)?.highlight
        : nil,
      age: isAvailable && dDay.showsAge ? DDayAge(birthDate: dDay.schedule.date, today: today) : nil,
      photo: nil
    )
  }

  /// 사진만 바꾼 복사본.
  func withPhoto(_ photo: DDayWidgetPhoto?) -> DDayWidgetItem {
    DDayWidgetItem(
      dDay: self.dDay,
      folder: self.folder,
      status: self.status,
      nextMilestone: self.nextMilestone,
      age: self.age,
      photo: photo
    )
  }
}

/// 디데이 위젯이 보일 것.
public enum DDayWidgetContent: Hashable, Sendable {
  case dDay(DDayWidgetItem)
  /// 저장소에 디데이 없음 (자동).
  case noDDays
  /// 자동 + 고른 폴더에 디데이 없음.
  case emptyFolder
  /// 고르기 + 아직 안 고름.
  case notChosen
  /// 고르기 + 고른 디데이가 지워짐 (자동으로 바꾸지 않는다: 고른 것과 다른 디데이가 몰래 보이지 않게).
  case missing
  /// 저장소를 읽을 수 없음.
  case unavailable(UnavailableReason)

  /// 저장소를 읽을 수 없는 이유 (문구가 다르다).
  public enum UnavailableReason: Hashable, Sendable {
    /// 그룹 없음·이전 전·첫 잠금 해제 전·스키마 바뀐 업데이트 뒤·열기 실패 → "디데이 앱을 열어 주세요".
    case openApp
    /// 앱이 이전을 시도했다 실패 (`DDayStoreReader.isMigrationFailed`) → 저장 공간 안내.
    case migrationFailed
  }
}

/// 디데이·폴더·선택 → 보일 것 (순수 함수).
public enum DDayWidgetContentBuilder {
  /// 규칙:
  /// 1. 자동의 폴더가 지금 `folders` 에 없으면(지워짐) 전체로 본다 (앱 `CalendarFilter` 와 같은 원칙). 고른 폴더면
  ///    `dDay.folderID == folderID` 인 디데이만, 전체면 모두(미분류 포함).
  /// 2. 자동: 후보가 비면 저장소 전체가 비었을 때 `.noDDays`, 아니면 `.emptyFolder`. 아니면 홈 목록 순서
  ///    (`DDayListOrder.entries`: 다가오는 → 세는 중 → 지난 → 계산 불가, 같은 값이면 입력 순서)의 맨 앞.
  /// 3. 고르기: nil 이면 `.notChosen`, 있으면 그 디데이(폴더 무관), 없으면 `.missing`.
  /// 4. 상태는 `today` 로 계산하므로 항목 날짜마다 자동 선택이 바뀔 수 있다.
  public static func content(
    dDays: [DDay],
    folders: [DDayFolder],
    selection: DDayWidgetSelection,
    today: CalendarDay
  ) -> DDayWidgetContent {
    switch selection {
    case .specific(nil):
      return .notChosen
    case let .specific(id?):
      guard let dDay = dDays.first(where: { $0.id == id }) else { return .missing }
      return .dDay(DDayWidgetItem(dDay: dDay, folders: folders, today: today))
    case let .automatic(folderID):
      let existingFolderID = folderID.flatMap { id in folders.contains { $0.id == id } ? id : nil }
      let candidates = existingFolderID.map { id in dDays.filter { $0.folderID == id } } ?? dDays
      guard let first = DDayListOrder.entries(candidates, today: today, schedule: \.schedule).first else {
        return dDays.isEmpty ? .noDDays : .emptyFolder
      }
      return .dDay(DDayWidgetItem(dDay: first.item, folders: folders, today: today))
    }
  }
}
