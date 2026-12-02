import Core
import Foundation
import Testing
@testable import DesignSystem

struct AppPaletteTests {
  /// PRODUCT §2 "디자인 팔레트" 폴더 색 값 (라이트, 다크).
  static let folderExpected: [FolderColor: (light: UInt32, dark: UInt32)] = [
    .blushPink: (0xFF8FB1, 0xFF8FB1),
    .cherryBlossom: (0xFFD1DC, 0xE8B0BE),
    .rose: (0xF4B6C2, 0xDB98A6),
    .coral: (0xFFA8A0, 0xF08C84),
    .peach: (0xFFC6A8, 0xF0A989),
    .tangerine: (0xFFB98A, 0xEBA070),
    .butter: (0xFFE8A3, 0xE8CF7E),
    .cream: (0xF5E6CC, 0xD9C7A8),
    .latte: (0xDCC3A8, 0xC0A389),
    .pistachio: (0xD4EDA2, 0xB6D184),
    .sage: (0xC5DCB5, 0xA7C296),
    .mint: (0xA8E6CF, 0x7FCFB2),
    .aqua: (0xA0E7E5, 0x7FCFCC),
    .powderBlue: (0xC8E4F2, 0xA2C8DC),
    .skyBlue: (0xA8D8FF, 0x86BCEB),
    .periwinkle: (0xB8C4FF, 0x98A6F0),
    .lavender: (0xC9B6FF, 0xA996F0),
    .lilac: (0xE0C3F5, 0xC6A3E0),
    .mauve: (0xE2B4D2, 0xC898B8),
    .cloud: (0xDCD6E2, 0xBDB5C4),
  ]

  @Test("폴더 색 값이 PRODUCT §2 팔레트와 같다", arguments: FolderColor.allCases)
  func folder(color: FolderColor) throws {
    let expected = try #require(Self.folderExpected[color])
    let actual = AppPalette.folder(color)
    #expect(actual.light == expected.light)
    #expect(actual.dark == expected.dark)
  }

  @Test("화면 색 값이 PRODUCT §2 팔레트와 같다 (배경·카드·글자·강조·글자 강조)")
  func screenColors() {
    #expect(AppPalette.background == ColorToken(light: 0xFFF8F6, dark: 0x1E1A22))
    #expect(AppPalette.card == ColorToken(light: 0xFFFFFF, dark: 0x2A2430))
    #expect(AppPalette.text == ColorToken(light: 0x4A3F4B, dark: 0xF3ECF5))
    #expect(AppPalette.accent == ColorToken(light: 0xFF8FB1, dark: 0xFF8FB1))
    #expect(AppPalette.accentText == ColorToken(light: 0xC7366B, dark: 0xFF8FB1))
    #expect(AppPalette.onPastel == ColorToken(light: 0x4A3F4B, dark: 0x2A2430))
  }

  /// WCAG 상대 휘도 대비. 글자로 쓰는 강조색은 배경·카드 위에서 4.5:1 이상이어야 한다.
  @Test("글자 강조색과 글자색이 배경·카드 위에서 대비 4.5:1 이상 (라이트·다크)")
  func contrast() {
    for surface in [AppPalette.background, AppPalette.card] {
      for foreground in [AppPalette.accentText, AppPalette.text] {
        #expect(Self.contrast(foreground.light, surface.light) >= 4.5)
        #expect(Self.contrast(foreground.dark, surface.dark) >= 4.5)
      }
    }
  }

  @Test("강조 버튼 글자(onPastel)는 강조색 채우기 위에서 대비 4.5:1 이상 (라이트·다크)")
  func prominentButtonContrast() {
    #expect(Self.contrast(AppPalette.onPastel.light, AppPalette.accent.light) >= 4.5)
    #expect(Self.contrast(AppPalette.onPastel.dark, AppPalette.accent.dark) >= 4.5)
  }

  @Test("파스텔 위 글자(onPastel)는 폴더 색 위에서 대비 4.5:1 이상 (라이트·다크)", arguments: FolderColor.allCases)
  func onPastelContrast(color: FolderColor) {
    let token = AppPalette.folder(color)
    #expect(Self.contrast(AppPalette.onPastel.light, token.light) >= 4.5)
    #expect(Self.contrast(AppPalette.onPastel.dark, token.dark) >= 4.5)
  }

  /// 합성 토큰 한 개: 토큰, 깔린 색, 글자 불투명도 × 10, PRODUCT §2 에 적은 값.
  struct BlendCase {
    let token: ColorToken
    let base: ColorToken
    let a10: UInt32
    let expected: ColorToken
  }

  @Test("옅은 채우기·점 토큰은 글자색을 바탕 위에 합성한 불투명 값이다 (라이트·다크, PRODUCT §2 값)")
  func blendedTokens() {
    let text = AppPalette.text
    let cases = [
      BlendCase(
        token: AppPalette.subtleOnBackground, base: AppPalette.background, a10: 1,
        expected: ColorToken(light: 0xEDE6E5, dark: 0x332F37)
      ),
      BlendCase(
        token: AppPalette.subtleOnCard, base: AppPalette.card, a10: 1,
        expected: ColorToken(light: 0xEDECED, dark: 0x3E3844)
      ),
      BlendCase(
        token: AppPalette.pageDotInactive, base: AppPalette.background, a10: 2,
        expected: ColorToken(light: 0xDBD3D4, dark: 0x49444C)
      ),
    ]
    for item in cases {
      #expect(item.token.light == Self.blend(text.light, over: item.base.light, a10: item.a10))
      #expect(item.token.dark == Self.blend(text.dark, over: item.base.dark, a10: item.a10))
      #expect(item.token == item.expected)
    }
  }

  /// 글자색 `foreground` 를 불투명도 a10/10 으로 `background` 위에 합성한 색. 채널마다 sRGB 0~255 정수로
  /// (f·a10 + b·(10 − a10) + 5) / 10 (정수 나눗셈이라 반올림, .5 는 올림). 실수 식으로 바꾸면 반올림 경계 값이 달라질 수 있다.
  static func blend(_ foreground: UInt32, over background: UInt32, a10: UInt32) -> UInt32 {
    var result: UInt32 = 0
    for shift: UInt32 in [16, 8, 0] {
      let front = (foreground >> shift) & 0xFF
      let back = (background >> shift) & 0xFF
      result |= ((front * a10 + back * (10 - a10) + 5) / 10) << shift
    }
    return result
  }

  static func contrast(_ first: UInt32, _ second: UInt32) -> Double {
    let (high, low) = (
      max(self.luminance(first), self.luminance(second)),
      min(self.luminance(first), self.luminance(second))
    )
    return (high + 0.05) / (low + 0.05)
  }

  static func luminance(_ hex: UInt32) -> Double {
    func channel(_ value: UInt32) -> Double {
      let srgb = Double(value) / 255
      return srgb <= 0.040_45 ? srgb / 12.92 : pow((srgb + 0.055) / 1.055, 2.4)
    }
    return 0.2126 * channel((hex >> 16) & 0xFF) + 0.7152 * channel((hex >> 8) & 0xFF) + 0.0722 * channel(hex & 0xFF)
  }
}
