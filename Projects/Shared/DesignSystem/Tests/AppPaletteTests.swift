import Core
import Foundation
import Testing
@testable import DesignSystem

struct AppPaletteTests {
  /// PRODUCT §2 "디자인 팔레트" 폴더 색 값 (라이트, 다크).
  static let folderExpected: [FolderColor: (light: UInt32, dark: UInt32)] = [
    .blushPink: (0xFF8FB1, 0xFF8FB1),
    .lavender: (0xC9B6FF, 0xA996F0),
    .peach: (0xFFC6A8, 0xF0A989),
    .mint: (0xA8E6CF, 0x7FCFB2),
    .butter: (0xFFE8A3, 0xE8CF7E),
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
