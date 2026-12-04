import Foundation
import SwiftData

/// V1 저장 형식 (1.0.0). 출시 뒤에는 필드·저장 문자열을 고치지 않는다 (PRODUCT §3). 바꿀 때는 V2 + 마이그레이션 단계.
///
/// 출시 전 변경: `reminderDisabledDaysBefore` 추가 (기본값 `[]` 로 기존 개발용 저장소가 경량 마이그레이션된다).
/// `reminderEveryHundredDays`·`reminderAnniversaries` 추가 (기본값 `true` 로 기존 행은 켜짐으로 읽힌다.
/// 기본값은 지우지 않는다). 버전 1.0.0 유지.
///
/// 출시 전 변경: 사진 썸네일(`photoThumbnail`, `.externalStorage`)·사진 id(`photoID`) 추가 (optional·기본값 nil 로 기존
/// 개발용 저장소가 열린다, `DDayStoreLegacyOpenTests` 로 확인), 압축본 모델 `DDayPhotoRecord` 추가. 버전 1.0.0 유지.
///
/// 출시 전 변경: 폴더. `DDayRecord.folderID`(optional·기본값 nil, 옛 행은 미분류), 폴더 모델 `DDayFolderRecord`, 저장소
/// 메타 모델 `DDayStoreMetaRecord` 추가. 새 모델은 옛 저장소에 행이 없어 경량 마이그레이션으로 열린다
/// (`DDayStoreLegacyOpenTests` 의 두 사본으로 확인). 버전 1.0.0 유지.
///
/// 출시 전 변경: 나이 표시 `DDayRecord.showsAge` 추가 (기본값 `false` 로 기존 행은 꺼짐으로 읽힌다, 기본값은 지우지 않는다,
/// `DDayStoreLegacyOpenTests` 의 폴더 V1 사본으로 확인). 버전 1.0.0 유지.
///
/// 출시 전 변경: 알림 범주 (디데이 / 연 단위 / 100일 단위). 기존 필드는 이름을 그대로 두고 뜻을 범주에 맞춰 이어 쓴다
/// (`reminderDaysBefore`·`reminderDisabledDaysBefore` = 디데이 알림 날짜, `reminderAnniversaries` = 연 단위 켜짐,
/// `reminderEveryHundredDays` = 100일 단위 켜짐). 새 필드 `reminderDDayIsEnabled`(기본값 `true`)·
/// `reminderAnniversaryDaysBefore`·`reminderHundredDayDaysBefore`(optional·기본값 nil = 이 필드가 없던 옛 행) 추가.
/// 옛 행 이어받기는 `DDayRecordMapping` 이 한다 (`DDayStoreLegacyOpenTests` 의 나이 V1 사본으로 확인). 버전 1.0.0 유지.
///
/// 출시 전 변경: 기념일 목록 보기 `timelineShowsHundredDays`·`timelineShowsAnniversaries` 추가 (기본값 `true` 로 기존 행은
/// 둘 다 켜짐으로 읽힌다, 기본값은 지우지 않는다, `DDayStoreLegacyTimelineFilterOpenTests` 로 확인). 버전 1.0.0 유지.
///
/// 출시 전 변경: D-day 당일 포함 `countingIncludesStartDay` 추가 (기본값 `false` 로 기존 행은 꺼짐으로 읽힌다,
/// 기본값은 지우지 않는다, `DDayStoreLegacyCountingOpenTests` 로 확인). 버전 1.0.0 유지.
enum DDaySchemaV1: VersionedSchema {
  static let versionIdentifier = Schema.Version(1, 0, 0)
  static var models: [any PersistentModel.Type] {
    [DDayRecord.self, DDayPhotoRecord.self, DDayFolderRecord.self, DDayStoreMetaRecord.self]
  }

  /// 디데이 한 행. 모두 기본 타입의 평평한 필드다 (중첩 구조체·관계 없음). 값의 뜻은 `DDayRecordMapping` 이 정한다.
  @Model
  final class DDayRecord {
    @Attribute(.unique) var id: UUID
    var title: String
    var dateKind: String
    var dateYear: Int
    var dateMonth: Int
    var dateDay: Int
    var dateIsLeapMonth: Bool
    var repeatRule: String
    var countingStyle: String
    /// 알림 전체 스위치.
    var reminderIsEnabled: Bool
    /// 디데이 알림의 켜진 날짜 (오름차순). 범주 날짜 필드가 없던 옛 행에서는 모든 범주의 날짜 출처다.
    var reminderDaysBefore: [Int]
    /// 디데이 알림의 고정 선택지 중 꺼진 날짜 (오름차순). 읽기는 켜진 필드만 본다 (켜진 필드에 없는 선택지는 꺼짐).
    /// 선언의 기본값 `[]` 은 지우지 않는다: 이 필드가 없던 저장소의 행이 이 값으로 채워져 경량 마이그레이션된다
    /// (기본값이 없으면 컨테이너를 열지 못한다).
    var reminderDisabledDaysBefore: [Int] = []
    /// 디데이 알림 켜짐 (전체 스위치와 별개). 선언의 기본값 `true` 는 지우지 않는다: 이 필드가 없던 저장소의 행이
    /// 이 값(켜짐)으로 채워진다 (기본값이 없으면 컨테이너를 열지 못한다).
    var reminderDDayIsEnabled: Bool = true
    /// 100일 단위 알림 켜짐 (옛 이름 그대로, 뜻은 100일 단위 범주). 선언의 기본값 `true` 는 지우지 않는다: 이 필드가
    /// 없던 저장소의 행이 이 값으로 채워진다 (기본값이 없으면 컨테이너를 열지 못한다).
    var reminderEveryHundredDays: Bool = true
    /// 100일 단위 알림의 켜진 날짜 (오름차순). nil 이면 이 필드가 없던 옛 행이다 (읽기 규칙은 `DDayRecordMapping`).
    /// optional(기본값 nil)은 non-optional 로 바꾸지 않는다: 옛 행 표시가 nil 이다.
    var reminderHundredDayDaysBefore: [Int]?
    /// 연 단위(N주년) 알림 켜짐 (옛 이름 그대로). 기본값 `true` 는 위와 같은 이유로 지우지 않는다.
    var reminderAnniversaries: Bool = true
    /// 연 단위 알림의 켜진 날짜 (오름차순). nil 이면 이 필드가 없던 옛 행이다. optional 은 위와 같은 이유로 유지한다.
    var reminderAnniversaryDaysBefore: [Int]?
    var reminderHour: Int
    var reminderMinute: Int
    var createdAt: Date
    var updatedAt: Date
    /// 사진 썸네일 JPEG. `photoID` 와 둘 다 있을 때만 사진으로 읽는다 (`DDayRecordMapping.photo`).
    /// optional(기본값 nil)은 non-optional 로 바꾸지 않는다: 이 필드가 없던 저장소의 행이 nil 로 채워진다 (기본값 없는
    /// non-optional 이면 컨테이너를 열지 못한다). `DDayRecordFields` 와 `apply(_:)` 는 사진 필드를 다루지 않는다
    /// (사진은 Impl 이 `DDayPhotoChange` 대로 따로 쓴다).
    @Attribute(.externalStorage) var photoThumbnail: Data?
    /// 사진 버전 id. 압축본 행(`DDayPhotoRecord.photoID`)과 같아야 짝이다. optional 은 위와 같은 이유로 유지한다.
    var photoID: UUID?
    /// 폴더 id. nil 이면 미분류. 없는 폴더를 가리키면 읽을 때 미분류로 본다 (`DDayRecordMapping.dDay(from:photo:folderIDs:timelineFilter:)`).
    /// optional(기본값 nil)은 non-optional 로 바꾸지 않는다: 이 필드가 없던 저장소의 행이 nil 로 채워진다.
    /// 사진 필드와 달리 `DDayRecordFields`·`apply(_:)` 가 옮긴다 (draft 전체가 이기는 규칙에 포함).
    var folderID: UUID?
    /// 목록 카드·상세 나이 표시. 선언의 기본값 `false` 는 지우지 않는다: 이 필드가 없던 저장소의 행이 이 값으로 채워진다.
    /// `DDayRecordFields`·`apply(_:)` 가 옮긴다.
    var showsAge: Bool = false
    /// 기념일 목록의 100일 단위 행 보임. 선언의 기본값 `true` 는 지우지 않는다: 이 필드가 없던 저장소의 행이 이 값(켜짐)으로
    /// 채워진다. `DDayRecordFields`·`apply(_:)` 에 넣지 않는다 (편집 저장이 덮지 않게, 쓰기는 `updateTimelineFilter` 만).
    /// `init(_:)` 도 대입하지 않는다 (새 행은 선언 기본값 = 켜짐).
    var timelineShowsHundredDays: Bool = true
    /// 기념일 목록의 연 단위(N주년) 행 보임. 위와 같다.
    var timelineShowsAnniversaries: Bool = true
    /// D-day 방식에서 디데이 당일을 1일로 세기. 선언의 기본값 `false` 는 지우지 않는다: 이 필드가 없던 저장소의 행이
    /// 이 값(꺼짐)으로 채워진다. `DDayRecordFields`·`apply(_:)` 가 옮긴다 (편집 저장이 덮는 draft 필드).
    var countingIncludesStartDay: Bool = false

    init(_ fields: DDayRecordFields) {
      self.id = fields.id
      self.title = fields.title
      self.dateKind = fields.dateKind
      self.dateYear = fields.dateYear
      self.dateMonth = fields.dateMonth
      self.dateDay = fields.dateDay
      self.dateIsLeapMonth = fields.dateIsLeapMonth
      self.repeatRule = fields.repeatRule
      self.countingStyle = fields.countingStyle
      self.countingIncludesStartDay = fields.countingIncludesStartDay
      self.reminderIsEnabled = fields.reminderIsEnabled
      self.reminderDaysBefore = fields.reminderDaysBefore
      self.reminderDisabledDaysBefore = fields.reminderDisabledDaysBefore
      self.reminderDDayIsEnabled = fields.reminderDDayIsEnabled
      self.reminderEveryHundredDays = fields.reminderEveryHundredDays
      self.reminderHundredDayDaysBefore = fields.reminderHundredDayDaysBefore
      self.reminderAnniversaries = fields.reminderAnniversaries
      self.reminderAnniversaryDaysBefore = fields.reminderAnniversaryDaysBefore
      self.reminderHour = fields.reminderHour
      self.reminderMinute = fields.reminderMinute
      self.createdAt = fields.createdAt
      self.updatedAt = fields.updatedAt
      self.folderID = fields.folderID
      self.showsAge = fields.showsAge
    }

    /// id 를 뺀 모든 필드를 `fields` 로 바꾼다 (같은 값도 대입해 나중 저장이 draft 전체로 이기게 한다).
    func apply(_ fields: DDayRecordFields) {
      self.title = fields.title
      self.dateKind = fields.dateKind
      self.dateYear = fields.dateYear
      self.dateMonth = fields.dateMonth
      self.dateDay = fields.dateDay
      self.dateIsLeapMonth = fields.dateIsLeapMonth
      self.repeatRule = fields.repeatRule
      self.countingStyle = fields.countingStyle
      self.countingIncludesStartDay = fields.countingIncludesStartDay
      self.reminderIsEnabled = fields.reminderIsEnabled
      self.reminderDaysBefore = fields.reminderDaysBefore
      self.reminderDisabledDaysBefore = fields.reminderDisabledDaysBefore
      self.reminderDDayIsEnabled = fields.reminderDDayIsEnabled
      self.reminderEveryHundredDays = fields.reminderEveryHundredDays
      self.reminderHundredDayDaysBefore = fields.reminderHundredDayDaysBefore
      self.reminderAnniversaries = fields.reminderAnniversaries
      self.reminderAnniversaryDaysBefore = fields.reminderAnniversaryDaysBefore
      self.reminderHour = fields.reminderHour
      self.reminderMinute = fields.reminderMinute
      self.createdAt = fields.createdAt
      self.updatedAt = fields.updatedAt
      self.folderID = fields.folderID
      self.showsAge = fields.showsAge
    }

    /// 지금 필드 값의 사본.
    var fields: DDayRecordFields {
      DDayRecordFields(
        id: self.id,
        title: self.title,
        dateKind: self.dateKind,
        dateYear: self.dateYear,
        dateMonth: self.dateMonth,
        dateDay: self.dateDay,
        dateIsLeapMonth: self.dateIsLeapMonth,
        repeatRule: self.repeatRule,
        countingStyle: self.countingStyle,
        countingIncludesStartDay: self.countingIncludesStartDay,
        reminderIsEnabled: self.reminderIsEnabled,
        reminderDaysBefore: self.reminderDaysBefore,
        reminderDisabledDaysBefore: self.reminderDisabledDaysBefore,
        reminderDDayIsEnabled: self.reminderDDayIsEnabled,
        reminderEveryHundredDays: self.reminderEveryHundredDays,
        reminderHundredDayDaysBefore: self.reminderHundredDayDaysBefore,
        reminderAnniversaries: self.reminderAnniversaries,
        reminderAnniversaryDaysBefore: self.reminderAnniversaryDaysBefore,
        reminderHour: self.reminderHour,
        reminderMinute: self.reminderMinute,
        createdAt: self.createdAt,
        updatedAt: self.updatedAt,
        folderID: self.folderID,
        showsAge: self.showsAge
      )
    }
  }

  /// 사진 압축본 한 행. 디데이 하나에 최대 하나 (`dDayID` unique). 목록(`fetchAll`)이 읽지 않도록 `DDayRecord` 와
  /// 따로 두고, 관계(`@Relationship`)는 두지 않는다 (평평한 행). 짝은 `dDayID`·`photoID` 로 묶고, 쓰기·지우기는
  /// Impl 이 `DDayRecord` 와 같은 save 에서 한다.
  @Model
  final class DDayPhotoRecord {
    @Attribute(.unique) var dDayID: UUID
    /// `DDayRecord.photoID` 와 같을 때만 그 디데이의 압축본이다.
    var photoID: UUID
    @Attribute(.externalStorage) var imageData: Data

    init(dDayID: UUID, photoID: UUID, imageData: Data) {
      self.dDayID = dDayID
      self.photoID = photoID
      self.imageData = imageData
    }
  }

  /// 폴더 한 행. 평평한 필드만 (관계 없음). 값의 뜻은 `DDayFolderMapping` 이 정한다.
  /// 이 모델은 폴더가 없던 저장소에 행이 없어 non-optional 필드도 경량 마이그레이션을 막지 않는다. 출시 뒤 필드를 더할
  /// 때는 `DDayRecord` 처럼 optional·기본값으로 더한다.
  @Model
  final class DDayFolderRecord {
    @Attribute(.unique) var id: UUID
    /// 기본 폴더 키 (`DefaultFolder`, 저장 문자열). 사용자가 만든 폴더는 nil. 이름을 바꿔도 남긴다 (기본 이름 되돌리기용).
    var systemKey: String?
    /// 사용자가 정한 이름. nil 이면 `systemKey` 의 기본 이름을 앱 언어로 보인다.
    var customName: String?
    var colorKey: String
    var iconKey: String
    /// 표시 순서 (오름차순). 기본 폴더는 `DefaultFolder.order`.
    var sortOrder: Int
    var createdAt: Date
    var updatedAt: Date

    init(_ fields: DDayFolderRecordFields) {
      self.id = fields.id
      self.systemKey = fields.systemKey
      self.customName = fields.customName
      self.colorKey = fields.colorKey
      self.iconKey = fields.iconKey
      self.sortOrder = fields.sortOrder
      self.createdAt = fields.createdAt
      self.updatedAt = fields.updatedAt
    }

    /// 지금 필드 값의 사본.
    var fields: DDayFolderRecordFields {
      DDayFolderRecordFields(
        id: self.id,
        systemKey: self.systemKey,
        customName: self.customName,
        colorKey: self.colorKey,
        iconKey: self.iconKey,
        sortOrder: self.sortOrder,
        createdAt: self.createdAt,
        updatedAt: self.updatedAt
      )
    }
  }

  /// 저장소 전체에 하나뿐인 메타 행 (`key == DDayStoreMetaRecord.mainKey`). 저장소 단위의 "한 번 했음" 표시를 둔다.
  /// 같은 저장소·같은 save 로 다른 행과 함께 남기려고 UserDefaults 가 아니라 여기에 둔다. 새 표시는 optional 필드로 더한다.
  @Model
  final class DDayStoreMetaRecord {
    static let mainKey = "main"

    @Attribute(.unique) var key: String
    /// 기본 폴더를 만든 시각. nil 이면 아직 만들지 않았다. 한 번 채우면 지우지 않는다.
    var defaultFoldersCreatedAt: Date?

    init(key: String) {
      self.key = key
    }
  }
}

typealias DDayRecord = DDaySchemaV1.DDayRecord
typealias DDayPhotoRecord = DDaySchemaV1.DDayPhotoRecord
typealias DDayFolderRecord = DDaySchemaV1.DDayFolderRecord
typealias DDayStoreMetaRecord = DDaySchemaV1.DDayStoreMetaRecord
