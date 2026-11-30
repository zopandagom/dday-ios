import Core
import SwiftUI

/// 폴더 아이콘 그림. DesignSystem `Sources/Assets.xcassets/FolderIcons` 의 템플릿 이미지이고(글자색으로 칠한다),
/// 이름은 `assetName` 한 곳에서만 정한다. 지금은 자리 표시(SF Symbol 을 뽑은 PNG)이고 같은 이름으로 교체한다.
public extension FolderIcon {
  /// 에셋 이름 (`FolderIcon<Name>`).
  var assetName: String {
    switch self {
    case .cake: "FolderIconCake"
    case .house: "FolderIconHouse"
    case .heart: "FolderIconHeart"
    case .star: "FolderIconStar"
    case .gift: "FolderIconGift"
    case .airplane: "FolderIconAirplane"
    case .graduationCap: "FolderIconGraduationCap"
    case .book: "FolderIconBook"
    case .musicNote: "FolderIconMusicNote"
    case .pawprint: "FolderIconPawprint"
    case .briefcase: "FolderIconBriefcase"
    case .sparkles: "FolderIconSparkles"
    }
  }

  /// 템플릿 이미지 (크기 조절 가능). 크기는 `FolderIconImage` 로 정한다.
  var image: Image {
    Image(self.assetName, bundle: .module)
      .renderingMode(.template)
      .resizable()
  }
}

/// 폴더 아이콘을 정사각형 칸에 맞춰 그린다. 에셋 이미지는 SF Symbol 과 달리 글꼴 크기를 따르지 않아서,
/// 칸 크기를 `relativeTo` 글자 스타일 기준의 `@ScaledMetric` 으로 두어 글자 크기 설정을 따라 커지게 한다.
/// 색은 바깥의 `foregroundStyle` 을 쓴다. 상태 없음.
public struct FolderIconImage: View {
  private let image: Image
  @ScaledMetric private var side: CGFloat

  /// - Parameters:
  ///   - size: 기본 글자 크기(Large)에서의 칸 한 변 (pt).
  ///   - textStyle: 칸 크기가 따라 커질 글자 스타일.
  public init(_ icon: FolderIcon, size: CGFloat, relativeTo textStyle: Font.TextStyle) {
    self.init(image: icon.image, size: size, relativeTo: textStyle)
  }

  init(image: Image, size: CGFloat, relativeTo textStyle: Font.TextStyle) {
    self.image = image
    self._side = ScaledMetric(wrappedValue: size, relativeTo: textStyle)
  }

  public var body: some View {
    self.image
      .scaledToFit()
      .frame(width: self.side, height: self.side)
  }
}
