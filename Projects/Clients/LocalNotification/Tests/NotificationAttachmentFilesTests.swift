import Foundation
import Testing
@testable import LocalNotificationImpl

struct NotificationAttachmentFilesTests {
  /// 테스트마다 따로 쓰는 임시 디렉터리 (아직 만들지 않은 경로).
  private let directory = FileManager.default.temporaryDirectory
    .appendingPathComponent(UUID().uuidString, isDirectory: true)
    .appendingPathComponent("NotificationAttachments", isDirectory: true)

  private func contents() throws -> [URL] {
    try FileManager.default.contentsOfDirectory(at: self.directory, includingPropertiesForKeys: nil)
  }

  private func cleanUp() {
    try? FileManager.default.removeItem(at: self.directory.deletingLastPathComponent())
  }

  @Test("기본 디렉터리는 임시 디렉터리의 NotificationAttachments")
  func defaultDirectory() {
    let expected = FileManager.default.temporaryDirectory.appendingPathComponent("NotificationAttachments")
    #expect(NotificationAttachmentFiles.defaultDirectory.standardizedFileURL.path
      == expected.standardizedFileURL.path)
  }

  @Test("write: 디렉터리가 없으면 만들고 .jpg 파일에 같은 바이트를 쓴다")
  func write() throws {
    defer { self.cleanUp() }
    let files = NotificationAttachmentFiles(directory: self.directory)
    let data = Data([0xFF, 0xD8, 0xFF, 0xE0, 0x01])
    let url = try files.write(data)
    #expect(url.pathExtension == "jpg")
    #expect(url.deletingLastPathComponent().standardizedFileURL == self.directory.standardizedFileURL)
    #expect(try Data(contentsOf: url) == data)
  }

  @Test("write: 같은 데이터를 두 번 쓰면 다른 파일 (요청마다 한 파일)")
  func writeTwice() throws {
    defer { self.cleanUp() }
    let files = NotificationAttachmentFiles(directory: self.directory)
    let data = Data([0xFF, 0xD8])
    let first = try files.write(data)
    let second = try files.write(data)
    #expect(first != second)
    #expect(try self.contents().count == 2)
  }

  @Test("reset: 남은 파일을 지우고 빈 디렉터리를 만든다 (없어도 만든다)")
  func reset() throws {
    defer { self.cleanUp() }
    let files = NotificationAttachmentFiles(directory: self.directory)
    files.reset()
    #expect(try self.contents().isEmpty)
    _ = try files.write(Data([0x01]))
    _ = try files.write(Data([0x02]))
    files.reset()
    #expect(try self.contents().isEmpty)
  }

  @Test("removeAll: 디렉터리를 지우고, 없어도 에러 없이 지나간다")
  func removeAll() throws {
    defer { self.cleanUp() }
    let files = NotificationAttachmentFiles(directory: self.directory)
    _ = try files.write(Data([0x01]))
    files.removeAll()
    #expect(!FileManager.default.fileExists(atPath: self.directory.path))
    files.removeAll()
    #expect(!FileManager.default.fileExists(atPath: self.directory.path))
  }
}
