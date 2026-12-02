import Core
import SwiftUI

/// 폴더 한 줄: 폴더 색 펠트 원 안의 카드색 펠트 원 위 원래 색 아이콘(`FeltBadge`) + 이름. 상세의 폴더 행·폴더 관리 목록이 쓴다.
/// 원은 caption 기준 `@ScaledMetric`(기본 26pt)이라 큰 글자에서 안의 아이콘과 같이 커진다.
/// 시스템 메뉴 Picker 안에서는 `FolderMenuLabel` 을 쓴다. 상태 없음.
public struct FolderLabel: View {
  private let title: Text
  private let fill: Color
  private let image: Image
  private let isInnerVisible: Bool
  @ScaledMetric(relativeTo: .caption) private var circleSide: CGFloat = 26

  public init(name: FolderName, color: FolderColor, icon: FolderIcon) {
    self.init(title: name.text, fill: color.color, image: icon.image, isInnerVisible: true)
  }

  private init(title: Text, fill: Color, image: Image, isInnerVisible: Bool) {
    self.title = title
    self.fill = fill
    self.image = image
    self.isInnerVisible = isInnerVisible
  }

  /// 미분류: 카드 위 옅은 채우기(`AppColor.subtleOnCard`) 펠트 통 원(안쪽 원 없음) 안의 미분류 아이콘
  /// (`AppImage.folderUnfiled`) + "미분류". 회색 위라 아이콘이 묻히지 않아 안쪽 원이 필요 없다.
  public static var unfiled: some View {
    FolderLabel(
      title: Text(FolderText.unfiled),
      fill: AppColor.subtleOnCard,
      image: AppImage.folderUnfiled.image,
      isInnerVisible: false
    )
  }

  public var body: some View {
    // `Label` 이 아니라 `HStack` 이다. List 행 안의 `Label` 은 행 구분선을 제목 시작점에 맞추고 행 높이를 키워,
    // 상세의 `LabeledContent` 값 자리에 두면 구분선이 오른쪽에만 그려지고 행 아래가 비었다.
    // 간격 15pt 는 예전 `Label` 이 List 행(폴더 관리 목록)에서 두던 원-이름 간격이다.
    HStack(spacing: 15) {
      FeltBadge(fill: self.fill, side: self.circleSide, isInnerVisible: self.isInnerVisible) {
        FolderIconImage(image: self.image, size: 15, relativeTo: .caption)
      }
      self.title
    }
  }
}
