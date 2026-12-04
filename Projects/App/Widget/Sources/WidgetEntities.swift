import AppIntents
import Core
import DDayStoreInterface
import Foundation
import WidgetFeature

// 위젯 설정 화면의 고를 거리 (디데이·폴더). 순서·이름·없는 id 처리는 WidgetFeature `DDayWidgetPicker` 가 정하고,
// 여기 Query 는 그 결과를 Entity 로 바꾸기만 한다. 사진·썸네일은 읽지 않는다 (위젯 메모리 한도).
// AppIntents 메타데이터 추출이 정적 프레임워크의 타입을 찾는지 확인하지 못해 Intent·Entity·Query 는 이 타깃에 둔다.

/// 위젯에 보일 디데이 하나 (설정의 "디데이" 고르기).
struct WidgetDDayEntity: AppEntity {
  static let typeDisplayRepresentation: TypeDisplayRepresentation = "widget.intent.dDay.type"
  static let defaultQuery = WidgetDDayQuery()

  let id: UUID
  let title: LocalizedStringResource
  let subtitle: LocalizedStringResource

  var displayRepresentation: DisplayRepresentation {
    DisplayRepresentation(title: self.title, subtitle: self.subtitle)
  }

  init(_ dDay: DDay, today: CalendarDay) {
    self.id = dDay.id
    self.title = DDayWidgetPicker.dDayTitle(dDay)
    self.subtitle = DDayWidgetPicker.dDaySubtitle(dDay, today: today)
  }
}

struct WidgetDDayQuery: EntityQuery {
  func entities(for identifiers: [UUID]) async throws -> [WidgetDDayEntity] {
    let today = Self.today()
    return await DDayWidgetPicker.dDays(withIDs: identifiers, in: Self.dDays())
      .map { WidgetDDayEntity($0, today: today) }
  }

  func suggestedEntities() async throws -> [WidgetDDayEntity] {
    let today = Self.today()
    return await DDayWidgetPicker.suggestedDDays(Self.dDays(), today: today)
      .map { WidgetDDayEntity($0, today: today) }
  }

  /// 읽기 실패(앱을 아직 열지 않음 등)면 빈 목록.
  private static func dDays() async -> [DDay] {
    do throws(DDayStoreError) {
      return try await WidgetStore.reader.fetchAllWithoutPhotos()
    } catch {
      return []
    }
  }

  private static func today() -> CalendarDay {
    CalendarDay(Date(), in: .autoupdatingCurrent)
  }
}

/// 위젯이 고를 폴더 (설정의 "폴더", 비우면 전체).
struct WidgetFolderEntity: AppEntity {
  static let typeDisplayRepresentation: TypeDisplayRepresentation = "widget.intent.folder.type"
  static let defaultQuery = WidgetFolderQuery()

  let id: UUID
  let title: LocalizedStringResource

  var displayRepresentation: DisplayRepresentation {
    DisplayRepresentation(title: self.title)
  }

  init(_ folder: DDayFolder) {
    self.id = folder.id
    self.title = DDayWidgetPicker.folderTitle(folder)
  }
}

struct WidgetFolderQuery: EntityQuery {
  func entities(for identifiers: [UUID]) async throws -> [WidgetFolderEntity] {
    await DDayWidgetPicker.folders(withIDs: identifiers, in: Self.folders()).map(WidgetFolderEntity.init)
  }

  func suggestedEntities() async throws -> [WidgetFolderEntity] {
    await Self.folders().map(WidgetFolderEntity.init)
  }

  /// `fetchFolders` 순서 그대로. 읽기 실패면 빈 목록.
  private static func folders() async -> [DDayFolder] {
    do throws(DDayStoreError) {
      return try await WidgetStore.reader.fetchFolders()
    } catch {
      return []
    }
  }
}
