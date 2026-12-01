import SwiftUI
import UIKit

public extension View {
  /// 화면 루트(App·Example 의 NavigationStack, 시트 내용)에 붙이는 기본값: 본문 글꼴(고운돋움), 글자색, 강조색(tint).
  /// 글꼴을 따로 정하지 않은 글자는 이 값을 쓰고, `.secondary`·`.tertiary` 는 이 글자색을 흐리게 한 색이다.
  func appTheme() -> some View {
    self
      .font(.readable(.body))
      .foregroundStyle(AppColor.text)
      .tint(AppColor.accentText)
  }

  /// 목록·폼 화면 배경 (`AppColor.background`). 시스템 목록 배경을 숨기고, push·시트 전환 중에도 같은 색이 보이게
  /// 내비게이션 컨테이너 배경도 둔다. 행 배경은 `appRowBackground()`.
  func appScreenBackground() -> some View {
    self
      .scrollContentBackground(.hidden)
      .background(AppColor.background)
      .containerBackground(AppColor.background, for: .navigation)
  }

  /// 강조 버튼 (`AppProminentButtonStyle`): Blush Pink(`AppColor.accent`) 펠트 캡슐에 파스텔 위 글자색(`AppColor.onPastel`).
  /// 누르는 동안은 `.appPressable` 과 같은 눌림이고, 막히면(`.disabled` 는 이 modifier 바깥) 캡슐·글자 모두 흐려진다.
  func appProminentButton() -> some View {
    self.buttonStyle(AppProminentButtonStyle())
  }

  /// 목록·폼 안의 글자 버튼(파괴 동작이 아닌 것): 글자를 글자 강조색(`AppColor.accentText`)으로, 막혀 있으면 흐린 글자색으로.
  /// 아이콘은 원래 색 에셋이라 칠하지 않고, 막혀 있으면 `AppImageIcon` 이 같은 값(`AppTheme.disabledOpacity`)으로 흐리게 한다.
  /// 루트 `appTheme()` 의 기본 글자색이 tint 보다 앞서 이런 버튼이 일반 글자처럼 보이기 때문에 따로 둔다 (iOS 27 시뮬레이터 실행 값).
  /// `.disabled` 는 이 modifier 바깥에 둔다 (막힘 여부를 환경에서 읽는다).
  func appTextButton() -> some View {
    self.modifier(AppTextButtonStyle())
  }

  /// 목록·폼 행 배경 (`AppColor.card`). 섹션·행을 묶은 `Group` 에 붙이면 안의 행 모두에 적용되고,
  /// 행에서 `listRowBackground` 를 따로 정하면 그 값이 우선한다.
  func appRowBackground() -> some View {
    self.listRowBackground(AppColor.card)
  }
}

/// DesignSystem 안에서 같이 쓰는 표시 값.
enum AppTheme {
  /// 막힌 버튼의 글자·아이콘 불투명도. 글자(`appTextButton()`), 원래 색 아이콘(`AppImageIcon`·`FolderIconImage`),
  /// 강조 버튼(`AppProminentButtonStyle`, 캡슐·글자 전체)이 같이 쓴다.
  /// Client Photo 의 사진 선택 버튼(`PhotoPickerButton`·`PhotoPickerButtonFake`)은 DesignSystem 을 쓰지 않아 같은 값을 다시 적는다.
  static let disabledOpacity: Double = 0.4
}

/// 펠트 캡슐 강조 버튼. 채우기는 Blush Pink(`AppColor.accent`), 글자는 파스텔 위 글자색(`AppColor.onPastel`):
/// 기본 tint(글자 강조색)로 쓰면 다크 모드에서 Blush Pink 위에 밝은 글자가 올라가 대비가 약 2:1 이 된다.
/// 캡슐은 라벨 크기(글자 줄 + 여백)를 따라가고 양 끝은 높이/2 반원이다(`FeltCapsule`). 큰 글자에서 라벨이 두 줄이 되면
/// 가운데 정렬한다. 눌림은 `AppPressEffect`(`.appPressable` 과 같음), 막히면 전체를 `AppTheme.disabledOpacity` 로 흐린다.
/// 여백은 환경의 `controlSize` 를 따른다 (`padding(for:)`). 상태 없음.
public struct AppProminentButtonStyle: ButtonStyle {
  public init() {}

  public func makeBody(configuration: Configuration) -> some View {
    AppProminentButtonLabel(configuration: configuration)
  }

  /// controlSize 별 라벨 여백 (pt): `.large` 와 그보다 큰 것은 가로 20·세로 14, 그 밖(`.regular`·`.small`·`.mini`)은 가로 16·세로 8.
  static func padding(for controlSize: ControlSize) -> EdgeInsets {
    switch controlSize {
    case .large, .extraLarge:
      EdgeInsets(top: 14, leading: 20, bottom: 14, trailing: 20)
    default:
      EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16)
    }
  }
}

private struct AppProminentButtonLabel: View {
  let configuration: ButtonStyleConfiguration
  @Environment(\.controlSize) private var controlSize
  @Environment(\.isEnabled) private var isEnabled

  var body: some View {
    self.configuration.label
      .multilineTextAlignment(.center)
      .foregroundStyle(AppColor.onPastel)
      .padding(AppProminentButtonStyle.padding(for: self.controlSize))
      .background(FeltCapsule(fill: AppColor.accent))
      .contentShape(Rectangle())
      .opacity(self.isEnabled ? 1 : AppTheme.disabledOpacity)
      .modifier(AppPressEffect(isPressed: self.configuration.isPressed))
  }
}

/// `appTextButton()` 의 글자색. 막혀 있으면 글자색을 흐리게 한다.
private struct AppTextButtonStyle: ViewModifier {
  @Environment(\.isEnabled) private var isEnabled

  func body(content: Content) -> some View {
    content.foregroundStyle(self.isEnabled ? AppColor.accentText : AppColor.text.opacity(AppTheme.disabledOpacity))
  }
}

/// SwiftUI 가 닿지 않는 UIKit 글자(내비게이션 바 제목, UIKit 바 버튼)의 글꼴·색. App·Example 앱이 시작할 때 한 번 부른다.
/// SwiftUI 툴바의 글자 버튼에는 바 버튼 appearance 가 닿지 않아(iOS 27 시뮬레이터 실행 값) 버튼 라벨에 `.font(.display(.body))` 를 준다.
/// 크기는 부를 때의 글자 크기 설정으로 정해진다 (앱을 띄운 채 글자 크기를 바꾸면 제목은 다시 켤 때 맞춰진다).
/// 시스템이 그리는 알림창·확인 대화상자·메뉴·분할 선택(segmented)·날짜 선택기·밀기 단추는 시스템 글꼴 그대로다.
public enum AppAppearance {
  @MainActor
  public static func apply() {
    let text = AppPalette.text.uiColor
    let bar = UINavigationBar.appearance()
    bar.largeTitleTextAttributes = [
      .font: AppFont.uiFont(display: true, style: .largeTitle, size: 34),
      .foregroundColor: text,
    ]
    bar.titleTextAttributes = [
      .font: AppFont.uiFont(display: true, style: .headline, size: 17),
      .foregroundColor: text,
    ]
    let item = UIBarButtonItem.appearance()
    for state in [UIControl.State.normal, .highlighted, .disabled] {
      item.setTitleTextAttributes([.font: AppFont.uiFont(display: true, style: .body, size: 17)], for: state)
    }
  }
}
