/// 폴더 색 팔레트 키 (PRODUCT §2 팔레트, 20색). 실제 색 값은 DesignSystem 이 정한다.
/// 순서(`allCases`)는 폴더 폼의 색 격자 순서다: 분홍 → 주황·노랑 → 베이지 → 초록 → 파랑 → 보라 → 회색 (저장하지 않으므로 바꿔도 된다).
/// rawValue(= case 이름)는 에셋 이름·로그·테스트에서 쓰는 안정 키라 `DefaultFolderTests` 가 목록을 고정한다
/// (case 이름을 바꾸면 테스트가 깨진다). 저장 문자열은 이 값을 쓰지 않고 DDayStore Impl 매핑의 리터럴로 쓴다 (값은 같다).
public enum FolderColor: String, CaseIterable, Hashable, Sendable {
  case blushPink
  case cherryBlossom
  case rose
  case coral
  case peach
  case tangerine
  case butter
  case cream
  case latte
  case pistachio
  case sage
  case mint
  case aqua
  case powderBlue
  case skyBlue
  case periwinkle
  case lavender
  case lilac
  case mauve
  case cloud
}
