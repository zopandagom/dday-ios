import Core
import DDayStoreInterface
import Foundation

/// `HomeModel` 의 디데이 목록(fetchAll 순서)을 다시 읽지 않고 고치는 규칙.
extension [DDay] {
  /// 같은 id 가 있으면 그 자리에서 바꾸고, 없으면 fetchAll 순서(생성 시각 → id 문자열)에 맞는 자리에 넣는다.
  /// 바꿀 때 기념일 보기는 가진 값을 둔다: 체크는 `setTimelineFilter`(체크 저장 결과)로만 바뀐다. 편집 결과의 체크는
  /// 그 쓰기가 읽은 순간 값이라 먼저 온 체크 저장 결과보다 낡았을 수 있다 (상세 모델 I8 과 같은 원칙).
  mutating func upsert(_ dDay: DDay) {
    if let index = self.firstIndex(where: { $0.id == dDay.id }) {
      self[index] = dDay.withTimelineFilter(self[index].timelineFilter)
      return
    }
    let index = self.firstIndex { existing in
      (existing.createdAt, existing.id.uuidString) > (dDay.createdAt, dDay.id.uuidString)
    } ?? self.endIndex
    self.insert(dDay, at: index)
  }

  /// 같은 id 의 기념일 보기만 바꾼다 (자리·다른 필드는 그대로). 없는 id 면 아무것도 하지 않고 false.
  @discardableResult
  mutating func setTimelineFilter(_ filter: DDayTimelineFilter, id: UUID) -> Bool {
    guard let index = self.firstIndex(where: { $0.id == id }) else { return false }
    self[index] = self[index].withTimelineFilter(filter)
    return true
  }
}
