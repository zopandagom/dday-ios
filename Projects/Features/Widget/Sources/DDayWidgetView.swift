import Core
import DDayStoreInterface
import DesignSystem
import SwiftUI
import WidgetKit

/// 디데이 위젯 한 항목의 화면. 크기(`family`)별 View 로 가른다.
///
/// - `containerBackground(for: .widget)` 는 **이 맨 바깥 한 곳에서** 모든 갈래(디데이·빈 상태·열 수 없음·잠금 화면·
///   틴트/투명·잠금 화면 렌더링)에 붙인다 (빠지면 iOS 17+ 가 "Please adopt containerBackground API" 로 그린다). 갈래별 View 는
///   붙이지 않는다. 바탕: 작게의 사진 없는 디데이는 폴더 색(미분류는 `AppColor.card`), 그 밖의 작게·중간은 `AppColor.card`
///   (사진은 내용으로 그 위에 그린다: 틴트·투명 모드에서 시스템이 바탕을 지워도 사진이 남는다), 잠금 화면 세 크기는 `Color.clear`.
/// - 탭: `.dDay` 면 그 디데이 상세 주소(`DDayWidgetLink.dDayURL`), 그 밖은 nil (앱만 연다).
/// - 큰 글자: 모든 갈래에 `dynamicTypeSize(...xxxLarge)` 상한 (달력 위젯과 같다).
/// - 가리지 않는다 (사용자 결정): `privacySensitive`·`redactionReasons` 를 쓰지 않는다.
public struct DDayWidgetView: View {
  let entry: DDayWidgetEntry
  let family: WidgetFamily

  public init(entry: DDayWidgetEntry, family: WidgetFamily) {
    self.entry = entry
    self.family = family
  }

  public var body: some View {
    self.content
      // 큰 글자: 작게·중간은 정보 줄이 여러 줄이라 달력 위젯과 같은 상한을 둔다 (넘으면 줄이 잘리거나 아이콘과 겹친다)
      .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
      .widgetURL(self.url)
      .containerBackground(for: .widget) {
        self.background
      }
  }

  @ViewBuilder
  private var content: some View {
    switch (self.entry.content, self.family) {
    case let (.dDay(item), .systemSmall):
      DDaySmallWidgetView(item: item)
    case let (.dDay(item), .accessoryCircular):
      DDayCircularWidgetView(item: item)
    case let (.dDay(item), .accessoryRectangular):
      DDayRectangularWidgetView(item: item)
    case let (.dDay(item), .accessoryInline):
      DDayInlineWidgetView(item: item)
    case let (.dDay(item), _):
      DDayMediumWidgetView(item: item)
    default:
      DDayWidgetMessageView(content: self.entry.content, family: self.family)
    }
  }

  private var url: URL? {
    guard case let .dDay(item) = self.entry.content else { return nil }
    return DDayWidgetLink.dDayURL(id: item.dDay.id)
  }

  @ViewBuilder
  private var background: some View {
    if self.family.isAccessory {
      Color.clear
    } else if self.family == .systemSmall, case let .dDay(item) = self.entry.content, item.photo == nil,
              let folder = item.folder
    {
      folder.color.color
    } else {
      AppColor.card
    }
  }
}

extension WidgetFamily {
  /// 잠금 화면(액세서리) 크기.
  var isAccessory: Bool {
    switch self {
    case .accessoryCircular, .accessoryRectangular, .accessoryInline: true
    default: false
    }
  }
}

/// 위젯 사진: 로더가 이미 디코딩한 `CGImage` 를 꽉 채워 그린다 (View 안 디코딩 없음). 틴트·투명 모드에서는 흑백으로 바랜다.
struct WidgetPhotoImage: View {
  let photo: DDayWidgetPhoto

  var body: some View {
    Color.clear
      .overlay {
        Image(decorative: self.photo.image, scale: 1)
          .resizable()
          .widgetAccentedRenderingMode(.desaturated)
          .scaledToFill()
      }
      .clipped()
  }
}

/// 사진이 없을 때 폴더 아이콘 (미분류는 `AppImage.folderUnfiled`). 원래 색 에셋을 `FolderIconImage`·`AppImageIcon` 칸으로
/// 그린다 (미분류 칸은 `FolderIconImage` 와 같이 body 기준으로 커진다).
struct WidgetFolderIcon: View {
  let folder: DDayFolder?
  let size: CGFloat

  var body: some View {
    if let folder {
      FolderIconImage(folder.icon, size: self.size, relativeTo: .body)
    } else {
      AppImageIcon(.folderUnfiled, size: self.size, relativeTo: .body)
    }
  }
}

/// 디데이 위젯의 글자색: 원래 색 모드에서 사진 위는 흰색, 폴더 색 위는 `AppColor.onPastel`, 기본 카드 위는 `AppColor.text`.
/// 틴트·투명·잠금 화면 모드에서는 시스템이 색을 입히므로 계층 스타일(`.primary`).
enum WidgetTextStyle {
  case onPhoto
  case onFolderColor
  case onCard

  func style(_ mode: WidgetRenderingMode) -> AnyShapeStyle {
    guard mode == .fullColor else { return AnyShapeStyle(.primary) }
    return switch self {
    case .onPhoto: AnyShapeStyle(Color.white)
    case .onFolderColor: AnyShapeStyle(AppColor.onPastel)
    case .onCard: AnyShapeStyle(AppColor.text)
    }
  }
}
