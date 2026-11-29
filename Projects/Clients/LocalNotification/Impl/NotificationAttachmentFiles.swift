import Foundation

/// 알림 썸네일 첨부용 임시 파일 (요청마다 한 파일). `UNUserNotificationCenter.add` 가 성공하면 시스템이 파일을 자기 저장소로
/// 옮기므로(시뮬레이터 실행 값) 정상이면 회차 끝에 남는 파일이 없다. 회차 시작에 `reset()`, 끝에 `removeAll()` 로
/// 지난 회차·강제 종료가 남긴 파일까지 정리한다.
///
/// 에러는 `write` 만 던지고(부르는 쪽이 첨부 실패로 센다) 정리는 실패를 무시한다. 경로는 로그에 쓰지 않는다.
struct NotificationAttachmentFiles: Sendable {
  /// 앱 임시 디렉터리의 `NotificationAttachments`.
  static var defaultDirectory: URL {
    FileManager.default.temporaryDirectory.appendingPathComponent("NotificationAttachments", isDirectory: true)
  }

  let directory: URL

  init(directory: URL = Self.defaultDirectory) {
    self.directory = directory
  }

  /// 디렉터리를 지우고(없으면 무시) 빈 디렉터리로 다시 만든다. 만들기 실패는 무시한다 (그 뒤 `write` 가 실패해 첨부 실패가 된다).
  func reset() {
    self.removeAll()
    try? FileManager.default.createDirectory(at: self.directory, withIntermediateDirectories: true)
  }

  /// `directory/<UUID>.jpg` 에 원자적으로 쓰고 URL 을 돌려준다. 디렉터리가 없으면 만든다.
  /// 확장자 `.jpg` 가 있어야 `UNNotificationAttachment` 가 형식을 알아본다 (없거나 `.dat` 이면 init 이 101 로 실패).
  func write(_ data: Data) throws -> URL {
    try FileManager.default.createDirectory(at: self.directory, withIntermediateDirectories: true)
    let url = self.directory.appendingPathComponent("\(UUID().uuidString).jpg", isDirectory: false)
    try data.write(to: url, options: .atomic)
    return url
  }

  /// 디렉터리를 지운다 (없거나 지우지 못해도 무시).
  func removeAll() {
    try? FileManager.default.removeItem(at: self.directory)
  }
}
