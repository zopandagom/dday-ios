import Core
import SwiftUI
import UIKit

/// 라이트·다크 두 벌의 sRGB 0xRRGGBB.
struct ColorToken: Hashable, Sendable {
  let light: UInt32
  let dark: UInt32

  /// 한 값뿐인 색 (라이트·다크가 같다).
  init(_ both: UInt32) {
    self.init(light: both, dark: both)
  }

  init(light: UInt32, dark: UInt32) {
    self.light = light
    self.dark = dark
  }

  /// 화면에 쓰는 색. 다크 모드에서는 다크 값으로 바뀐다.
  func color(opacity: CGFloat = 1) -> Color {
    let light = Self.uiColor(hex: self.light, alpha: opacity)
    let dark = Self.uiColor(hex: self.dark, alpha: opacity)
    return Color(UIColor { traits in
      traits.userInterfaceStyle == .dark ? dark : light
    })
  }

  /// UIKit appearance(내비게이션 바 글자)용.
  var uiColor: UIColor {
    let light = Self.uiColor(hex: self.light, alpha: 1)
    let dark = Self.uiColor(hex: self.dark, alpha: 1)
    return UIColor { traits in
      traits.userInterfaceStyle == .dark ? dark : light
    }
  }

  static func uiColor(hex: UInt32, alpha: CGFloat) -> UIColor {
    UIColor(
      red: CGFloat((hex >> 16) & 0xFF) / 255,
      green: CGFloat((hex >> 8) & 0xFF) / 255,
      blue: CGFloat(hex & 0xFF) / 255,
      alpha: alpha
    )
  }
}

/// 디자인 팔레트 값의 단일 출처 (PRODUCT §2 "디자인 팔레트"). 화면은 이 값을 `AppColor`·`FolderColor.color` 로 쓴다.
enum AppPalette {
  /// 화면 배경.
  static let background = ColorToken(light: 0xFFF8F6, dark: 0x1E1A22)
  /// 카드·목록 행 배경.
  static let card = ColorToken(light: 0xFFFFFF, dark: 0x2A2430)
  /// 글자.
  static let text = ColorToken(light: 0x4A3F4B, dark: 0xF3ECF5)
  /// 강조색(채우기). Blush Pink 는 한 값뿐이다.
  static let accent = ColorToken(0xFF8FB1)
  /// 글자로 쓰는 강조색(버튼·링크 글자, 토글). 라이트 배경에서 Blush Pink 는 대비가 약 2:1 이라
  /// 4.5:1 이상인 진한 핑크를 쓰고, 다크 배경에서는 Blush Pink(약 8:1) 그대로 쓴다.
  static let accentText = ColorToken(light: 0xC7366B, dark: 0xFF8FB1)
  /// 폴더 색·강조색 같은 파스텔 채우기 위의 글자. 라이트는 글자색, 다크는 카드색(#2A2430)이다:
  /// 다크 폴더 색(#A996F0 등) 위에서 밝은 글자는 2:1 안팎, 라이트 글자색도 4:1 이 안 되기 때문이다.
  static let onPastel = ColorToken(light: 0x4A3F4B, dark: 0x2A2430)

  // 옅은 채우기 (불투명). 펠트 도형은 흰 펠트에 색을 곱해(`colorMultiply`) 칠하므로 반투명 색이면 깔린 색이 비쳐
  // 질감과 색이 흐려진다. 그래서 글자색을 깔린 색 위에 합성한 값을 불투명 토큰으로 둔다.
  // 값 = 글자색 × a + 바탕 × (1 − a), 채널마다 sRGB 0~255 정수로 반올림 (AppPaletteTests 가 식으로 본다).

  /// 화면 배경 위 옅은 채우기 (글자 10% / 배경). 고르지 않은 칩.
  static let subtleOnBackground = ColorToken(light: 0xEDE6E5, dark: 0x332F37)
  /// 카드 위 옅은 채우기 (글자 10% / 카드). 고르지 않은 아이콘 칸, 미분류 폴더 원.
  static let subtleOnCard = ColorToken(light: 0xEDECED, dark: 0x3E3844)
  /// 현재 장이 아닌 장 표시 점 (글자 20% / 배경).
  static let pageDotInactive = ColorToken(light: 0xDBD3D4, dark: 0x49444C)

  /// 폴더 색 20개 (값은 `FolderColor.paletteToken`). Blush Pink 는 한 값뿐이라 라이트·다크가 같다.
  static func folder(_ color: FolderColor) -> ColorToken {
    color.paletteToken
  }
}

/// 화면에 쓰는 색 (`AppPalette` 의 값, 라이트·다크).
public enum AppColor {
  /// 화면 배경 (#FFF8F6 / #1E1A22).
  public static var background: Color { AppPalette.background.color() }
  /// 카드·목록 행 배경 (#FFFFFF / #2A2430).
  public static var card: Color { AppPalette.card.color() }
  /// 글자 (#4A3F4B / #F3ECF5). 루트 `appTheme()` 가 기본 글자색으로 둔다 (`.secondary` 는 이 색을 흐리게 한 것).
  public static var text: Color { AppPalette.text.color() }
  /// 강조색 채우기 (Blush Pink).
  public static var accent: Color { AppPalette.accent.color() }
  /// 글자로 쓰는 강조색 (#C7366B / #FF8FB1). 루트 `appTheme()` 가 tint 로 둔다.
  public static var accentText: Color { AppPalette.accentText.color() }
  /// 폴더 색·강조색처럼 파스텔 채우기 위의 글자 (#4A3F4B / #2A2430).
  public static var onPastel: Color { AppPalette.onPastel.color() }
  /// 사진 자리 표시처럼 사각형에 옅게 까는 채우기 (글자색 10% 반투명). 펠트 도형에는 불투명 토큰
  /// (`subtleOnBackground`·`subtleOnCard`·`pageDotInactive`)을 쓴다.
  public static var subtleFill: Color { AppPalette.text.color(opacity: 0.1) }
  /// 화면 배경 위 옅은 채우기 (#EDE6E5 / #332F37, 글자 10%를 배경 위에 합성한 불투명 색). 고르지 않은 칩.
  public static var subtleOnBackground: Color { AppPalette.subtleOnBackground.color() }
  /// 카드 위 옅은 채우기 (#EDECED / #3E3844, 글자 10%를 카드 위에 합성한 불투명 색). 고르지 않은 아이콘 칸, 미분류 폴더 원.
  public static var subtleOnCard: Color { AppPalette.subtleOnCard.color() }
  /// 현재 장이 아닌 장 표시 점 (#DBD3D4 / #49444C, 글자 20%를 배경 위에 합성한 불투명 색).
  public static var pageDotInactive: Color { AppPalette.pageDotInactive.color() }
}

extension FolderColor {
  /// 폴더 색 값 (라이트·다크). 색이 20개라 switch 를 함수(`AppPalette.folder`)에 두면 cyclomatic_complexity 에 걸려
  /// 계산 속성에 둔다. 값을 바꾸면 `AppPaletteTests`·PRODUCT §2 도 같이 바꾼다.
  var paletteToken: ColorToken {
    switch self {
    case .blushPink: ColorToken(0xFF8FB1)
    case .cherryBlossom: ColorToken(light: 0xFFD1DC, dark: 0xE8B0BE)
    case .rose: ColorToken(light: 0xF4B6C2, dark: 0xDB98A6)
    case .coral: ColorToken(light: 0xFFA8A0, dark: 0xF08C84)
    case .peach: ColorToken(light: 0xFFC6A8, dark: 0xF0A989)
    case .tangerine: ColorToken(light: 0xFFB98A, dark: 0xEBA070)
    case .butter: ColorToken(light: 0xFFE8A3, dark: 0xE8CF7E)
    case .cream: ColorToken(light: 0xF5E6CC, dark: 0xD9C7A8)
    case .latte: ColorToken(light: 0xDCC3A8, dark: 0xC0A389)
    case .pistachio: ColorToken(light: 0xD4EDA2, dark: 0xB6D184)
    case .sage: ColorToken(light: 0xC5DCB5, dark: 0xA7C296)
    case .mint: ColorToken(light: 0xA8E6CF, dark: 0x7FCFB2)
    case .aqua: ColorToken(light: 0xA0E7E5, dark: 0x7FCFCC)
    case .powderBlue: ColorToken(light: 0xC8E4F2, dark: 0xA2C8DC)
    case .skyBlue: ColorToken(light: 0xA8D8FF, dark: 0x86BCEB)
    case .periwinkle: ColorToken(light: 0xB8C4FF, dark: 0x98A6F0)
    case .lavender: ColorToken(light: 0xC9B6FF, dark: 0xA996F0)
    case .lilac: ColorToken(light: 0xE0C3F5, dark: 0xC6A3E0)
    case .mauve: ColorToken(light: 0xE2B4D2, dark: 0xC898B8)
    case .cloud: ColorToken(light: 0xDCD6E2, dark: 0xBDB5C4)
    }
  }
}

public extension FolderColor {
  /// 화면에 쓰는 색. 다크 모드에서는 다크 값으로 바뀐다.
  var color: Color {
    AppPalette.folder(self).color()
  }
}
