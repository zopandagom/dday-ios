import Core
import SwiftUI

/// 홈 필터 칩 (캡슐 버튼, 주아). 선택되면 폴더 색 배경(색이 없는 칩은 Blush Pink)에 진한 글자(`AppColor.onPastel`),
/// 아니면 옅은 채우기(`AppColor.subtleFill`)에 글자색. 고름이 바뀌면 색이 `AppMotion` 으로 바뀌고, 누르면 살짝 작아진다. 상태 없음.
public struct FolderChip: View {
  private let title: Text
  private let color: FolderColor?
  private let icon: FolderIcon?
  private let isSelected: Bool
  private let action: () -> Void

  /// - Parameters:
  ///   - color: 폴더 색. 전체·미분류 칩은 nil.
  ///   - icon: 폴더 아이콘. 없으면 이름만 보인다.
  public init(
    title: Text,
    color: FolderColor?,
    icon: FolderIcon?,
    isSelected: Bool,
    action: @escaping () -> Void
  ) {
    self.title = title
    self.color = color
    self.icon = icon
    self.isSelected = isSelected
    self.action = action
  }

  public var body: some View {
    Button(action: self.action) {
      HStack(spacing: 4) {
        if let icon = self.icon {
          FolderIconImage(icon, size: 14, relativeTo: .subheadline)
        }
        self.title
          .font(.display(.subheadline))
      }
      .foregroundStyle(self.isSelected ? AppColor.onPastel : AppColor.text)
      .padding(.horizontal, 14)
      .padding(.vertical, 8)
      .background(Capsule().fill(self.background))
      .appAnimation(.selection, value: self.isSelected)
    }
    .buttonStyle(.appPressable)
    .accessibilityAddTraits(self.isSelected ? .isSelected : [])
  }

  private var background: Color {
    guard self.isSelected else { return AppColor.subtleFill }
    return (self.color ?? .blushPink).color
  }
}
