import Foundation
import Testing
import UIKit
@testable import DesignSystem

struct AppFontTests {
  @Test("번들의 주아·고운돋움을 등록하고 그 PostScript 이름으로 UIFont 를 만들 수 있다")
  func registered() throws {
    let display = try #require(AppFont.names.display)
    let text = try #require(AppFont.names.text)
    #expect(display == "Jua-Regular")
    #expect(text == "GowunDodum-Regular")
    #expect(UIFont(name: display, size: 17) != nil)
    #expect(UIFont(name: text, size: 17) != nil)
  }

  @Test("appearance 용 글꼴은 등록한 글꼴이다 (제목은 주아, 본문은 고운돋움)")
  func uiFont() {
    #expect(AppFont.uiFont(display: true, style: .largeTitle, size: 34).fontName == "Jua-Regular")
    #expect(AppFont.uiFont(display: false, style: .body, size: 17).fontName == "GowunDodum-Regular")
  }

  @Test("라이선스 원문 두 개(주아·고운돋움)를 번들에서 읽는다 (OFL 1.1)")
  func licenses() {
    let licenses = AppFont.licenses
    #expect(licenses.map(\.id) == ["Jua", "GowunDodum"])
    for license in licenses {
      #expect(license.text.contains("SIL Open Font License, Version 1.1"))
    }
  }

  @Test("라이선스 글꼴 이름·라이선스 이름 문구 (ko·en)")
  func licenseNames() {
    func text(_ resource: LocalizedStringResource, _ identifier: String) -> String {
      var resource = resource
      resource.locale = Locale(identifier: identifier)
      return String(localized: resource)
    }
    #expect(text(FontLicense.Text.jua, "ko_KR") == "주아체 (Jua)")
    #expect(text(FontLicense.Text.jua, "en_US") == "Jua")
    #expect(text(FontLicense.Text.gowunDodum, "ko_KR") == "고운돋움 (Gowun Dodum)")
    #expect(text(FontLicense.Text.gowunDodum, "en_US") == "Gowun Dodum")
    #expect(text(FontLicense.Text.ofl, "ko_KR") == "SIL Open Font License 1.1")
    #expect(text(FontLicense.Text.ofl, "en_US") == "SIL Open Font License 1.1")
    #expect(AppFont.licenses.allSatisfy { $0.kind.key == FontLicense.Text.ofl.key })
  }
}
