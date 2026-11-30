import Core
import SwiftUI

/// 폴더 한 줄: 폴더 색 원 안의 아이콘(진한 글자색 `AppColor.onPastel`) + 이름. 상세의 폴더 행·폴더 관리 목록이 쓴다.
/// 시스템 메뉴 Picker 안에서는 `FolderMenuLabel` 을 쓴다. 상태 없음.
public struct FolderLabel: View {
  private let title: Text
  private let fill: Color
  private let iconColor: Color
  private let image: Image

  public init(name: FolderName, color: FolderColor, icon: FolderIcon) {
    self.init(title: name.text, fill: color.color, iconColor: AppColor.onPastel, image: icon.image)
  }

  private init(title: Text, fill: Color, iconColor: Color, image: Image) {
    self.title = title
    self.fill = fill
    self.iconColor = iconColor
    self.image = image
  }

  /// 미분류: 옅은 채우기(`AppColor.subtleFill`) 원 안의 글자색 `tray` 아이콘 + "미분류".
  public static var unfiled: some View {
    FolderLabel(
      title: Text(FolderText.unfiled),
      fill: AppColor.subtleFill,
      iconColor: AppColor.text,
      image: Image(systemName: "tray").resizable()
    )
  }

  public var body: some View {
    Label {
      self.title
    } icon: {
      FolderIconImage(image: self.image, size: 15, relativeTo: .caption)
        .foregroundStyle(self.iconColor)
        .frame(width: 26, height: 26)
        .background(Circle().fill(self.fill))
    }
  }
}
