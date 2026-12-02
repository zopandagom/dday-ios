/// 폴더 아이콘 키 (고정 목록, 24개). 그림은 DesignSystem 의 원래 색 에셋이다 (`FolderIcon.assetName`).
/// rawValue(= case 이름)는 저장 문자열이다 (DDayStore V1). 출시 뒤 바꾸지 않는다. `DefaultFolderTests` 가 목록을 고정한다.
/// 순서(`allCases`)는 폴더 폼의 아이콘 격자 순서다 (저장하지 않는다).
public enum FolderIcon: String, CaseIterable, Hashable, Sendable {
  case cake
  case house
  case heart
  case friends
  case star
  case gift
  case ring
  case flower
  case airplane
  case car
  case ticket
  case musicNote
  case coffee
  case camera
  case graduationCap
  case book
  case exam
  case briefcase
  case piggyBank
  case hospital
  case babyBottle
  case dumbbell
  case pawprint
  case sparkles
}
