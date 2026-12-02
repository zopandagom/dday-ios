import Core
import SwiftUI

/// 폴더 아이콘 그림. DesignSystem `Sources/Assets.xcassets/FolderIcons` 의 펠트 공예 사진이고 원래 색으로 그린다
/// (템플릿 아님, 칠하면 질감이 사라진다). 이름은 `assetName` 한 곳에서만 정한다. 미분류 아이콘은 `AppImage.folderUnfiled`.
public extension FolderIcon {
  /// 에셋 이름 (`FolderIcon<Name>`).
  var assetName: String {
    switch self {
    case .cake: "FolderIconCake"
    case .house: "FolderIconHouse"
    case .heart: "FolderIconHeart"
    case .friends: "FolderIconFriends"
    case .star: "FolderIconStar"
    case .gift: "FolderIconGift"
    case .ring: "FolderIconRing"
    case .flower: "FolderIconFlower"
    case .airplane: "FolderIconAirplane"
    case .car: "FolderIconCar"
    case .ticket: "FolderIconTicket"
    case .musicNote: "FolderIconMusicNote"
    case .coffee: "FolderIconCoffee"
    case .camera: "FolderIconCamera"
    case .graduationCap: "FolderIconGraduationCap"
    case .book: "FolderIconBook"
    case .exam: "FolderIconExam"
    case .briefcase: "FolderIconBriefcase"
    case .piggyBank: "FolderIconPiggyBank"
    case .hospital: "FolderIconHospital"
    case .babyBottle: "FolderIconBabyBottle"
    case .dumbbell: "FolderIconDumbbell"
    case .pawprint: "FolderIconPawprint"
    case .sparkles: "FolderIconSparkles"
    }
  }

  /// 원래 색 이미지 (크기 조절 가능, 장식). 크기는 `FolderIconImage` 로 정한다.
  var image: Image {
    Image(decorative: self.assetName, bundle: .module)
      .renderingMode(.original)
      .resizable()
  }
}

/// 폴더 아이콘을 정사각형 칸에 맞춰 원래 색으로 그린다 (`SquareAssetImage`: 칸 크기는 `relativeTo` 글자 스타일 기준의
/// `@ScaledMetric` 으로 글자 크기 설정을 따라 커지고, 막힌 버튼 안에서는 흐리게, 장식). 상태 없음.
public struct FolderIconImage: View {
  private let image: Image
  private let size: CGFloat
  private let textStyle: Font.TextStyle

  /// - Parameters:
  ///   - size: 기본 글자 크기(Large)에서의 칸 한 변 (pt).
  ///   - textStyle: 칸 크기가 따라 커질 글자 스타일.
  public init(_ icon: FolderIcon, size: CGFloat, relativeTo textStyle: Font.TextStyle) {
    self.init(image: icon.image, size: size, relativeTo: textStyle)
  }

  init(image: Image, size: CGFloat, relativeTo textStyle: Font.TextStyle) {
    self.image = image
    self.size = size
    self.textStyle = textStyle
  }

  public var body: some View {
    SquareAssetImage(image: self.image, size: self.size, relativeTo: self.textStyle)
  }
}
