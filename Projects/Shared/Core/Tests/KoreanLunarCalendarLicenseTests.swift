import Foundation
import Testing
@testable import Core

struct KoreanLunarCalendarLicenseTests {
  @Test("앱에 보이는 라이선스 원문이 음력 표 머리말의 원본 라이선스와 같다")
  func sourceLicenseMatchesTableHeader() throws {
    // 테스트 파일 위치에서 Sources/Calendar/KoreanLunarTable.swift 를 찾는다 (Core/Tests → Core/Sources).
    let table = URL(fileURLWithPath: #filePath)
      .deletingLastPathComponent()
      .deletingLastPathComponent()
      .appendingPathComponent("Sources/Calendar/KoreanLunarTable.swift")
    let source = try String(contentsOf: table, encoding: .utf8)
    // 머리말의 "// Copyright" 부터 첫 빈 주석이 아닌 줄(코드) 전까지의 주석에서 "// " 를 떼어 원문을 만든다.
    let lines = source.components(separatedBy: "\n")
    let start = try #require(lines.firstIndex { $0.hasPrefix("// Copyright (c)") })
    let end = try #require(lines[start...].firstIndex { !$0.hasPrefix("//") })
    let header = lines[start ..< end]
      .map { $0 == "//" ? "" : String($0.dropFirst(3)) }
      .joined(separator: "\n")
      .trimmingCharacters(in: .whitespacesAndNewlines)
    #expect(KoreanLunarCalendar.sourceLicense == header)
  }
}
