import CoreText
import SwiftUI
import UIKit

/// 앱 글꼴 (PRODUCT §2 "폰트"): 주아(제목·숫자·칩·강조 버튼)와 고운돋움(본문). 둘 다 SIL Open Font License 1.1 이고
/// 라이선스 원문을 번들에 함께 싣는다 (`Fonts/*-OFL.txt`, 앱 정보 화면이 `licenses` 로 보인다).
/// 두 글꼴 모두 한글과 기본 라틴 글자가 있어 한국어·영어 화면에 같은 글꼴을 쓴다. 글꼴에 없는 글자(악센트 라틴·가나·이모지)는
/// 시스템이 그 글자만 다른 글꼴로 그린다.
///
/// 이 모듈 리소스 번들의 글꼴 파일을 처음 쓸 때(`Font.display`·`Font.readable`·`AppAppearance.apply()`) 프로세스 범위로 한 번
/// 등록한다 (Info.plist `UIAppFonts` 는 메인 번들 파일만 찾아 Example 앱에 닿지 않는다). 등록에 실패하면 시스템 둥근 글꼴로 그린다.
/// 크기는 Dynamic Type 기본(Large) 크기에서 글자 크기 설정을 따라 커진다 (`Font.custom(_:size:relativeTo:)`).
/// 두 글꼴 모두 굵기가 하나뿐이라 손쉬운 사용 '굵은 텍스트'를 켜도 굵어지지 않는다.
public enum AppFont {
  /// 등록한 글꼴의 PostScript 이름. 등록·조회에 실패하면 nil (시스템 둥근 글꼴로 대신한다).
  struct Names: Sendable {
    let display: String?
    let text: String?
  }

  /// 처음 읽을 때 한 번 등록한다 (static let 은 스레드 안전하게 한 번만 초기화된다).
  static let names = Names(
    display: Self.register(file: Self.displayFile),
    text: Self.register(file: Self.textFile)
  )

  static let displayFile = "Jua-Regular"
  static let textFile = "GowunDodum-Regular"

  /// 앱 정보 화면에 보이는 글꼴 라이선스 (주아·고운돋움 순). 원문을 읽지 못한 글꼴은 빠진다.
  /// 처음 읽을 때 한 번만 파일을 읽는다 (화면이 다시 그려질 때마다 읽지 않는다).
  public static let licenses: [FontLicense] = [
    (id: "Jua", name: FontLicense.Text.jua, file: "Jua-OFL"),
    (id: "GowunDodum", name: FontLicense.Text.gowunDodum, file: "GowunDodum-OFL"),
  ].compactMap { entry in
    guard let url = Self.resourceURL(entry.file, extension: "txt"),
          let text = try? String(contentsOf: url, encoding: .utf8) else { return nil }
    return FontLicense(id: entry.id, name: entry.name, kind: FontLicense.Text.ofl, text: text)
  }

  /// Dynamic Type 기본(Large) 크기 (pt). `Font.custom(_:size:relativeTo:)` 가 여기서부터 키운다.
  static func baseSize(_ style: Font.TextStyle) -> CGFloat {
    self.baseSizes[style] ?? 17
  }

  private static let baseSizes: [Font.TextStyle: CGFloat] = [
    .largeTitle: 34, .title: 28, .title2: 22, .title3: 20, .headline: 17, .body: 17,
    .callout: 16, .subheadline: 15, .footnote: 13, .caption: 12, .caption2: 11,
  ]

  /// UIKit appearance(내비게이션 바 제목·바 버튼)용. 지금 글자 크기 설정으로 키운 크기다.
  static func uiFont(display: Bool, style: UIFont.TextStyle, size: CGFloat) -> UIFont {
    let name = display ? self.names.display : self.names.text
    guard let name, let font = UIFont(name: name, size: size) else {
      let system = UIFont.systemFont(ofSize: size, weight: display ? .bold : .regular)
      let rounded = system.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: size) } ?? system
      return UIFontMetrics(forTextStyle: style).scaledFont(for: rounded)
    }
    return UIFontMetrics(forTextStyle: style).scaledFont(for: font)
  }

  /// 번들의 글꼴 파일을 등록하고 PostScript 이름을 돌려준다. 파일이 없거나 이름을 읽지 못하면 nil.
  /// 이미 등록돼 있어 등록이 실패해도(같은 프로세스에서 다시 부름) 이름은 파일에서 읽는다.
  private static func register(file: String) -> String? {
    guard let url = self.resourceURL(file, extension: "ttf") else { return nil }
    CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    guard let descriptors = CTFontManagerCreateFontDescriptorsFromURL(url as CFURL) as? [CTFontDescriptor],
          let first = descriptors.first
    else { return nil }
    return CTFontDescriptorCopyAttribute(first, kCTFontNameAttribute) as? String
  }

  /// 리소스 번들 안 파일 (번들 바로 아래 또는 `Fonts/` 아래).
  private static func resourceURL(_ name: String, extension ext: String) -> URL? {
    Bundle.module.url(forResource: name, withExtension: ext)
      ?? Bundle.module.url(forResource: name, withExtension: ext, subdirectory: "Fonts")
  }
}

/// 글꼴 하나의 라이선스 (앱 정보 화면).
public struct FontLicense: Identifiable, Sendable {
  /// 글꼴 이름 문구. 이 모듈의 `Localizable.xcstrings`(ko·en).
  enum Text {
    /// 라이선스 이름 ("SIL Open Font License 1.1", 고유 이름이라 ko·en 같은 값).
    static var ofl: LocalizedStringResource {
      LocalizedStringResource("font.license.ofl", bundle: .atURL(Bundle.module.bundleURL))
    }

    static var jua: LocalizedStringResource {
      LocalizedStringResource("font.license.jua", bundle: .atURL(Bundle.module.bundleURL))
    }

    static var gowunDodum: LocalizedStringResource {
      LocalizedStringResource("font.license.gowunDodum", bundle: .atURL(Bundle.module.bundleURL))
    }
  }

  public let id: String
  /// 화면에 보이는 글꼴 이름 ("주아체 (Jua)").
  public let name: LocalizedStringResource
  /// 라이선스 이름 문구 ("SIL Open Font License 1.1").
  public let kind: LocalizedStringResource
  /// 라이선스 원문 (영문 OFL 1.1 전문, 번역하지 않는다).
  public let text: String
}

public extension Font {
  /// 제목·숫자·칩·강조 버튼 글꼴 (주아). `style` 의 기본 크기에서 글자 크기 설정을 따라 커진다.
  static func display(_ style: Font.TextStyle) -> Font {
    guard let name = AppFont.names.display else {
      return .system(style, design: .rounded).bold()
    }
    return .custom(name, size: AppFont.baseSize(style), relativeTo: style)
  }

  /// 본문 글꼴 (고운돋움). `style` 의 기본 크기에서 글자 크기 설정을 따라 커진다.
  static func readable(_ style: Font.TextStyle) -> Font {
    guard let name = AppFont.names.text else {
      return .system(style, design: .rounded)
    }
    return .custom(name, size: AppFont.baseSize(style), relativeTo: style)
  }
}
