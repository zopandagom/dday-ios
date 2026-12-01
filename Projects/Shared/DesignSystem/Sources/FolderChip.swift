import Core
import SwiftUI

/// 홈 필터 칩 (펠트 캡슐 버튼, 주아). 선택되면 폴더 색 펠트 캡슐(색이 없는 칩은 Blush Pink)에 진한 글자(`AppColor.onPastel`),
/// 아니면 배경 위 옅은 채우기(`AppColor.subtleOnBackground`) 펠트 캡슐에 글자색. 폴더 아이콘은 카드색 펠트 원(배지) 위에 올려
/// 같은 계열 색 캡슐 위에서도 묻히지 않게 한다(고름과 상관없이 늘 둔다). 아이콘 없는 칩도 배지 높이를 최소 높이로 둬 칩 높이가 같다.
/// 미분류 칩은 `unfiled(isSelected:action:)` 로 만들고 미분류 아이콘(`AppImage.folderUnfiled`)을 같은 배지에 올린다.
/// 고름이 바뀌면 색이 `AppMotion` 으로 바뀌고, 누르면 살짝 작아진다. 상태 없음.
public struct FolderChip: View {
  private let title: Text
  private let color: FolderColor?
  private let icon: Image?
  private let isSelected: Bool
  private let action: () -> Void
  /// 아이콘 배지(카드색 펠트 원) 지름. 아이콘(14pt)과 같은 글자 스타일 기준이라 큰 글자에서 같이 커진다.
  @ScaledMetric(relativeTo: .subheadline) private var badgeSide: CGFloat = 18

  /// - Parameters:
  ///   - color: 폴더 색. 전체·[폴더 관리] 칩은 nil.
  ///   - icon: 폴더 아이콘. 없으면 이름만 보인다.
  public init(
    title: Text,
    color: FolderColor?,
    icon: FolderIcon?,
    isSelected: Bool,
    action: @escaping () -> Void
  ) {
    self.init(title: title, color: color, image: icon?.image, isSelected: isSelected, action: action)
  }

  private init(
    title: Text,
    color: FolderColor?,
    image: Image?,
    isSelected: Bool,
    action: @escaping () -> Void
  ) {
    self.title = title
    self.color = color
    self.icon = image
    self.isSelected = isSelected
    self.action = action
  }

  public var body: some View {
    Button(action: self.action) {
      HStack(spacing: 4) {
        if let icon = self.icon {
          ZStack {
            FeltCircle(fill: AppColor.card)
              .frame(width: self.badgeSide, height: self.badgeSide)
            FolderIconImage(image: icon, size: 14, relativeTo: .subheadline)
          }
        }
        self.title
          .font(.display(.subheadline))
      }
      .frame(minHeight: self.badgeSide)
      .foregroundStyle(self.isSelected ? AppColor.onPastel : AppColor.text)
      .padding(.horizontal, 14)
      .padding(.vertical, 8)
      .background(FeltCapsule(fill: self.background))
      .appAnimation(.selection, value: self.isSelected)
    }
    .buttonStyle(.appPressable)
    .accessibilityAddTraits(self.isSelected ? .isSelected : [])
  }

  /// 미분류 칩: 미분류 아이콘(`AppImage.folderUnfiled`) + "미분류". 고르면 색이 없는 칩처럼 Blush Pink 다.
  public static func unfiled(isSelected: Bool, action: @escaping () -> Void) -> FolderChip {
    FolderChip(
      title: Text(FolderText.unfiled),
      color: nil,
      image: AppImage.folderUnfiled.image,
      isSelected: isSelected,
      action: action
    )
  }

  private var background: Color {
    guard self.isSelected else { return AppColor.subtleOnBackground }
    return (self.color ?? .blushPink).color
  }
}
