import Core
import SwiftUI

/// 폴더 한 줄: 폴더 색 원 안의 원래 색 아이콘 + 이름. 상세의 폴더 행·폴더 관리 목록이 쓴다.
/// 시스템 메뉴 Picker 안에서는 `FolderMenuLabel` 을 쓴다. 상태 없음.
public struct FolderLabel: View {
  private let title: Text
  private let fill: Color
  private let image: Image

  public init(name: FolderName, color: FolderColor, icon: FolderIcon) {
    self.init(title: name.text, fill: color.color, image: icon.image)
  }

  private init(title: Text, fill: Color, image: Image) {
    self.title = title
    self.fill = fill
    self.image = image
  }

  /// 미분류: 옅은 채우기(`AppColor.subtleFill`) 원 안의 미분류 아이콘(`AppImage.folderUnfiled`) + "미분류".
  public static var unfiled: some View {
    FolderLabel(
      title: Text(FolderText.unfiled),
      fill: AppColor.subtleFill,
      image: AppImage.folderUnfiled.image
    )
  }

  public var body: some View {
    Label {
      self.title
    } icon: {
      FolderIconImage(image: self.image, size: 15, relativeTo: .caption)
        .frame(width: 26, height: 26)
        .background(Circle().fill(self.fill))
    }
  }
}
