import SwiftUI
import UIKit

/// 화면 아이콘 에셋 (DesignSystem `Sources/Assets.xcassets/Icons`, 미분류 폴더 아이콘은 `FolderIcons/FolderIconUnfiled`).
/// 이름은 `assetName` 한 곳에서만 정한다. 펠트 공예 사진이라 원래 색으로 그린다(템플릿 아님, 다크용 이미지 없음).
/// 모두 장식이다: 쓰는 곳마다 글자(Label 제목)나 접근성 라벨이 따로 있어 그림은 VoiceOver 가 읽지 않는다.
public enum AppImage: CaseIterable, Sendable {
  case info, folderManage, add, heart, phone, lock, loadError, filterEmpty
  case photoPlaceholder, photoAdd, check, trash, chevron
  /// 홈 툴바 [달력으로 보기].
  case calendar
  /// 달력 [이전 달] (`chevron` 의 좌우 짝).
  case chevronLeft
  /// 달력 달 제목 옆 연월 창 열기 (`chevron` 의 아래 방향 짝).
  case chevronDown
  /// 달력 툴바 [음력 보기].
  case moon
  /// 달력 툴바 [오늘].
  case today
  /// 디데이 상세 툴바 [공유].
  case share
  case folderUnfiled

  /// 에셋 이름 (`Icon<Name>`, 미분류는 `FolderIconUnfiled`).
  public var assetName: String {
    switch self {
    case .info: "IconInfo"
    case .folderManage: "IconFolderManage"
    case .add: "IconAdd"
    case .heart: "IconHeart"
    case .phone: "IconPhone"
    case .lock: "IconLock"
    case .loadError: "IconLoadError"
    case .filterEmpty: "IconFilterEmpty"
    case .photoPlaceholder: "IconPhotoPlaceholder"
    case .photoAdd: "IconPhotoAdd"
    case .check: "IconCheck"
    case .trash: "IconTrash"
    case .chevron: "IconChevron"
    case .calendar: "IconCalendar"
    case .chevronLeft: "IconChevronLeft"
    case .chevronDown: "IconChevronDown"
    case .moon: "IconMoon"
    case .today: "IconToday"
    case .share: "IconShare"
    case .folderUnfiled: "FolderIconUnfiled"
    }
  }

  /// Client(사진 선택 버튼)처럼 DesignSystem 을 쓰지 않는 곳에 넘기는 값.
  public var resource: ImageResource {
    ImageResource(name: self.assetName, bundle: .module)
  }

  /// 원래 색 이미지 (크기 조절 가능, 장식). 크기는 `AppImageIcon` 으로 정한다.
  public var image: Image {
    Image(decorative: self.assetName, bundle: .module)
      .renderingMode(.original)
      .resizable()
  }

  /// 툴바 버튼 아이콘 칸 (pt). 바 버튼은 글자 크기 설정을 따르지 않는다.
  public static let toolbarSide: CGFloat = 24
  /// 밀어서 삭제 버튼 아이콘 칸 (pt).
  public static let swipeActionSide: CGFloat = 24

  /// 시스템이 라벨에서 Image 만 꺼내 그리는 곳(툴바·밀어서 삭제·메뉴 Picker)용: `side` pt 정사각형으로 미리 그린
  /// 원래 색 이미지. 그런 곳은 frame 을 버리고 에셋 내재 크기로 그리기 때문이다. 에셋을 못 읽으면 빈 이미지.
  @MainActor
  public func renderedImage(side: CGFloat) -> Image {
    Image(uiImage: RenderedImageCache.image(named: self.assetName, side: side))
      .renderingMode(.original)
  }
}

public extension AppImage {
  /// 흰 펠트 도형 에셋 (DesignSystem `Sources/Assets.xcassets/Shapes`). 화면 아이콘(`AppImage.allCases`)과 따로 둔다.
  /// 흰색·무채색이라 쓰는 곳에서 `colorMultiply` 로 팔레트 색을 칠한다 (`FeltCircle`·`FeltCapsule`·`FeltBadge`).
  /// 이름은 `assetName` 한 곳에서만 정한다.
  enum Felt: CaseIterable, Sendable {
    case capsule
    case circle

    /// 에셋 이름 (`Shape<Name>`).
    public var assetName: String {
      switch self {
      case .capsule: "ShapeCapsule"
      case .circle: "ShapeCircle"
      }
    }

    /// 원래 색 이미지 (크기 조절 가능, 장식).
    var image: Image {
      self.baseImage.resizable()
    }

    /// 크기 조절 전 원래 색 이미지. `Canvas` 에서 그릴 때 쓴다 (`GraphicsContext.resolve`).
    var baseImage: Image {
      Image(decorative: self.assetName, bundle: .module)
        .renderingMode(.original)
    }
  }
}

/// 화면 아이콘을 정사각형 칸에 맞춰 원래 색으로 그린다 (장식). 상태 없음.
public struct AppImageIcon: View {
  private let image: AppImage
  private let size: CGFloat
  private let textStyle: Font.TextStyle?

  /// - Parameters:
  ///   - size: 기본 글자 크기(Large)에서의 칸 한 변 (pt).
  ///   - textStyle: 칸 크기가 따라 커질 글자 스타일. nil 이면 고정 크기 (고정 원·바 안).
  public init(_ image: AppImage, size: CGFloat, relativeTo textStyle: Font.TextStyle?) {
    self.image = image
    self.size = size
    self.textStyle = textStyle
  }

  public var body: some View {
    SquareAssetImage(image: self.image.image, size: self.size, relativeTo: self.textStyle)
  }
}

/// 에셋 아이콘을 정사각형 칸에 맞춰 원래 색으로 그린다. 에셋 이미지는 SF Symbol 과 달리 글꼴 크기를 따르지 않아서,
/// `textStyle` 이 있으면 칸 크기를 그 글자 스타일 기준의 `@ScaledMetric` 으로 두어 글자 크기 설정을 따라 커지게 하고,
/// nil 이면 고정 크기다. 원래 색 이미지는 `foregroundStyle` 로 흐려지지 않아서, 막힌 버튼 안에서는 글자처럼
/// `AppTheme.disabledOpacity` 로 흐리게 그린다. 장식이라 VoiceOver 가 읽지 않는다. 상태 없음.
struct SquareAssetImage: View {
  private let image: Image
  private let size: CGFloat
  private let isScaled: Bool
  @ScaledMetric private var scaledSide: CGFloat
  @Environment(\.isEnabled) private var isEnabled

  init(image: Image, size: CGFloat, relativeTo textStyle: Font.TextStyle?) {
    self.image = image
    self.size = size
    self.isScaled = textStyle != nil
    self._scaledSide = ScaledMetric(wrappedValue: size, relativeTo: textStyle ?? .body)
  }

  var body: some View {
    let side = self.isScaled ? self.scaledSide : self.size
    self.image
      .scaledToFit()
      .frame(width: side, height: side)
      .opacity(self.isEnabled ? 1 : AppTheme.disabledOpacity)
      .accessibilityHidden(true)
  }
}

/// 미리 그린 원래 색 이미지 캐시 (에셋 이름·칸 크기별로 한 번만 그린다). 시스템이 라벨에서 Image 만 꺼내 그리는 곳
/// (툴바·밀어서 삭제·메뉴 Picker)이 쓴다. View body 에서만 쓰므로 메인 액터에 둔다.
/// 키는 이렇게 쓰는 에셋 수 × 글자 크기 설정 단계 수라 작아서 지우지 않는다.
@MainActor
enum RenderedImageCache {
  private struct Key: Hashable {
    let name: String
    let side: CGFloat
    let dimmed: Bool
  }

  private static var images: [Key: UIImage] = [:]

  /// `side` pt 정사각형으로 그린 원래 색(`.alwaysOriginal`) 이미지. 에셋을 못 읽으면 빈 `UIImage()` (캐시하지 않는다).
  /// `dimmed` 면 막힌 상태처럼 `AppTheme.disabledOpacity` 로 흐리게 그린다. 메뉴 Picker 는 라벨에서 Image 만 꺼내
  /// `.opacity` 같은 수정자를 믿을 수 없어서, 흐림을 그림 자체에 넣는다.
  static func image(named name: String, side: CGFloat, dimmed: Bool = false) -> UIImage {
    let key = Key(name: name, side: side, dimmed: dimmed)
    if let image = self.images[key] {
      return image
    }
    guard let asset = UIImage(named: name, in: .module, with: nil) else { return UIImage() }
    let rendered = UIGraphicsImageRenderer(size: CGSize(width: side, height: side)).image { context in
      context.cgContext.interpolationQuality = .high
      asset.draw(
        in: CGRect(x: 0, y: 0, width: side, height: side),
        blendMode: .normal,
        alpha: dimmed ? AppTheme.disabledOpacity : 1
      )
    }
    // 렌더러 결과는 `.automatic` 이라 시스템이 템플릿으로 칠할 수 있어 원래 색으로 고정한다.
    let image = rendered.withRenderingMode(.alwaysOriginal)
    self.images[key] = image
    return image
  }
}
