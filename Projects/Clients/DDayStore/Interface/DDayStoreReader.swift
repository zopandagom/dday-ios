import Foundation

/// 위젯이 쓰는 읽기 전용 저장소. 앱의 `DDayStoreClient` 와 따로 둔다 (앱 화면이 쓰지 않는 메서드라서). Impl 과 Fake 가 둘 다
/// 따른다. Impl 은 앱과 위젯이 함께 쓰는 App Group 저장소를 읽기 전용으로 열고, 파일이 없으면 열지 않으며(`.loadFailed`),
/// 기본 폴더를 만들거나 옛 저장소를 옮기지 않는다.
///
/// 메모리: 목록은 사진을 읽지 않고, 보일 디데이 하나의 사진만 따로 읽는다 (위젯 메모리 한도).
/// `.loadFailed` 는 일시적일 수 있다 (앱이 아직 저장소를 옮기지 않음, 기기 첫 잠금 해제 전, 스키마가 바뀐 업데이트 뒤 앱을
/// 열기 전). 실패는 기억하지 않아 다음 호출이 다시 연다.
public protocol DDayStoreReader: Sendable {
  /// `DDayStoreClient.fetchAll()` 과 같은 순서·같은 값이되 사진을 읽지 않는다 (`DDay.photo` 는 늘 nil).
  func fetchAllWithoutPhotos() async throws(DDayStoreError) -> [DDay]
  /// `DDayStoreClient.fetchFolders()` 와 같다 (읽기 전용 입구는 기본 폴더를 만들지 않는다).
  func fetchFolders() async throws(DDayStoreError) -> [DDayFolder]
  /// `DDayStoreClient.fetchPhoto(id:)` 와 같다 (압축본).
  func fetchPhoto(id: UUID) async throws(DDayStoreError) -> Data?
  /// 그 디데이의 썸네일 JPEG. 사진이 없으면 nil. 디데이가 없으면 `.notFound`, 열기·읽기 실패 `.loadFailed`.
  func fetchThumbnail(id: UUID) async throws(DDayStoreError) -> Data?
  /// 앱의 마지막 이전 시도가 실패했는지 (그룹의 실패 표시). 그룹이 없으면 false. 저장소를 열지 않고 던지지 않는다.
  func isMigrationFailed() async -> Bool
}
