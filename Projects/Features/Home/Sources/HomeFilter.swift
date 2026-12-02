import Foundation

/// 홈 칩 필터.
public enum HomeFilter: Hashable, Sendable {
  case all
  case folder(UUID)
  /// 폴더 없음, 또는 지금 폴더 목록에 없는 폴더를 가리킴.
  case unfiled
}
