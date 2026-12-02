import Core
import DesignSystem
import SwiftUI

/// 폴더 추가·수정 폼 (관리 시트 안 push). 이름·색 20(5열 격자)·아이콘 24. 상태를 읽어 그리기만 하고 입력은 이벤트로 넘긴다.
/// 배경·행은 팔레트, 체크·아이콘은 원래 색 에셋(`AppImage.check`·`FolderIconImage`)이다. 색 원·아이콘 칸은 펠트 원(`FeltBadge`)이고,
/// 고른 색·아이콘 칸은 색 테두리 + 카드색 안쪽 원(같은 계열 색 위 아이콘이 묻히지 않게), 고르지 않은 아이콘 칸은 `AppColor.subtleOnCard` 통 원이다.
/// 아이콘 칸은 큰 글자에서 커지고(title3 기준) 격자 열 수는 너비에 들어가는 만큼이다 (`FolderFormLayout`).
/// 저장 중에는 뒤로 가기와 시트 끌어내림을 막는다. 고른 색·아이콘 칸은 `AppMotion` 으로 조금 커지고(동작 줄이기면 그대로),
/// 고르기·저장 성공·저장 실패에 햅틱을 준다 (`FolderManagerHaptics`).
public struct FolderFormView: View {
  let model: FolderFormModel

  /// 아이콘 칸 지름. 큰 글자에서 안의 아이콘(title3 기준)과 같이 커진다.
  @ScaledMetric(relativeTo: .title3) private var iconCellSide: CGFloat = 44
  /// 아이콘 격자 너비 (화면 배치 값, Model 상태 아님). 열 수를 정하는 데만 쓴다.
  @State private var iconGridWidth: CGFloat = 0

  public init(model: FolderFormModel) {
    self.model = model
  }

  public var body: some View {
    Form {
      Group {
        self.sections
      }
      .appRowBackground()
    }
    .appScreenBackground()
    .navigationTitle(Text(self.isAdd ? FolderManagerText.formAddTitle : FolderManagerText.formEditTitle))
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      ToolbarItem(placement: .confirmationAction) {
        if self.model.phase == .saving {
          ProgressView()
        } else {
          Button {
            self.model.saveButtonTapped()
          } label: {
            Text(FolderManagerText.formSave)
              .font(.display(.body))
          }
          .disabled(!self.model.canSave)
        }
      }
    }
    .navigationBarBackButtonHidden(self.model.phase == .saving)
    .interactiveDismissDisabled(self.model.phase == .saving)
    .alert(
      Text(FolderManagerText.saveFailedTitle),
      isPresented: Binding(
        get: { self.model.isSaveFailedAlertPresented },
        set: { isPresented in
          if !isPresented {
            self.model.saveFailedAlertDismissed()
          }
        }
      )
    ) {
      Button {} label: {
        Text(FolderManagerText.formConfirm)
      }
    } message: {
      Text(FolderManagerText.saveFailedMessage)
    }
    .sensoryFeedback(trigger: self.model.phase) { old, new in
      FolderManagerHaptics.formPhaseChanged(from: old, to: new)
    }
    .sensoryFeedback(trigger: self.model.isSaveFailedAlertPresented) { _, isPresented in
      FolderManagerHaptics.alertPresented(isPresented)
    }
    .sensoryFeedback(.selection, trigger: self.model.color)
    .sensoryFeedback(.selection, trigger: self.model.icon)
  }

  /// 미리보기·이름·색·아이콘 섹션.
  @ViewBuilder
  private var sections: some View {
    Section {
      self.preview
        .frame(maxWidth: .infinity, alignment: .center)
        .listRowBackground(Color.clear)
    }
    Section {
      TextField(
        text: Binding(
          get: { self.model.nameText },
          set: { self.model.nameChanged($0) }
        )
      ) {
        Text(FolderManagerText.namePlaceholder)
      }
    } header: {
      Text(FolderManagerText.formName)
    } footer: {
      if self.model.nameValidation == .tooLong {
        Text(FolderManagerText.nameTooLong(FolderNameRule.maxLength))
          .foregroundStyle(.red)
      } else {
        Text(FolderManagerText.nameLength(self.model.nameLength, FolderNameRule.maxLength))
      }
    }
    Section {
      LazyVGrid(columns: Self.colorColumns, spacing: 12) {
        ForEach(FolderColor.allCases, id: \.self) { color in
          self.colorButton(color)
        }
      }
      .padding(.vertical, 4)
    } header: {
      Text(FolderManagerText.formColor)
    }
    Section {
      LazyVGrid(columns: self.iconColumns, spacing: 12) {
        ForEach(FolderIcon.allCases, id: \.self) { icon in
          self.iconButton(icon)
        }
      }
      .onGeometryChange(for: CGFloat.self) { proxy in
        proxy.size.width
      } action: { width in
        self.iconGridWidth = width
      }
      .padding(.vertical, 4)
    } header: {
      Text(FolderManagerText.formIcon)
    }
  }

  /// 색 격자: 고정 5열 (20색 = 4줄). 색 원은 고정 크기라 큰 글자에서도 열 수가 그대로다.
  private static let colorColumns = Array(
    repeating: GridItem(.flexible(), spacing: FolderFormLayout.iconSpacing),
    count: FolderFormLayout.colorColumns
  )

  private var iconColumns: [GridItem] {
    let count = FolderFormLayout.iconColumnCount(width: self.iconGridWidth, cellSide: self.iconCellSide)
    return Array(repeating: GridItem(.flexible(), spacing: FolderFormLayout.iconSpacing), count: count)
  }

  private var isAdd: Bool {
    self.model.mode == .add
  }

  /// 저장될 모습 미리보기. 이름이 비면 자리 표시 문구.
  @ViewBuilder
  private var preview: some View {
    let name = FolderNameRule.normalized(self.model.nameText)
    FolderChip(
      title: name.isEmpty ? Text(FolderManagerText.namePlaceholder) : Text(verbatim: name),
      color: self.model.color,
      icon: self.model.icon,
      isSelected: true
    ) {}
      .allowsHitTesting(false)
      .accessibilityHidden(true)
  }

  private func colorButton(_ color: FolderColor) -> some View {
    let isSelected = self.model.color == color
    return Button {
      self.model.colorSelected(color)
    } label: {
      // 40pt 고정: 안의 체크도 고정 크기라 큰 글자에서 넘치지 않고, 5열 격자가 한 줄에 들어간다.
      FeltBadge(fill: color.color, side: 40, isInnerVisible: isSelected) {
        if isSelected {
          AppImageIcon(.check, size: 22, relativeTo: nil)
        }
      }
      .appSelectionScale(isSelected: isSelected)
      .appAnimation(.selection, value: isSelected)
    }
    .buttonStyle(.appPressable)
    .accessibilityLabel(Text(FolderManagerText.colorName(color)))
    .accessibilityAddTraits(isSelected ? .isSelected : [])
  }

  private func iconButton(_ icon: FolderIcon) -> some View {
    let isSelected = self.model.icon == icon
    return Button {
      self.model.iconSelected(icon)
    } label: {
      FeltBadge(
        fill: isSelected ? self.model.color.color : AppColor.subtleOnCard,
        side: self.iconCellSide,
        isInnerVisible: isSelected
      ) {
        FolderIconImage(icon, size: 24, relativeTo: .title3)
      }
      .appSelectionScale(isSelected: isSelected)
      .appAnimation(.selection, value: isSelected)
      .appAnimation(.selection, value: self.model.color)
    }
    .buttonStyle(.appPressable)
    .accessibilityLabel(Text(FolderManagerText.iconName(icon)))
    .accessibilityAddTraits(isSelected ? .isSelected : [])
  }
}
