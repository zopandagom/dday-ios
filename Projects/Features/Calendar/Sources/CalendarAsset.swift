/// Calendar 의 에셋 이름 (`Sources/Assets.xcassets`). 이름은 여기 한 곳에만 쓴다.
/// 모두 원래 색(펠트 공예 사진, DESIGN_ASSETS 묶음 5·"E. 달력")이다.
enum CalendarAsset {
  /// N주년 항목 표시 아이콘 (216×216 PNG 알파).
  static let anniversaryMarker = "CalendarMarkerAnniversary"
  /// 100일 단위 항목 표시 아이콘 (216×216 PNG 알파).
  static let hundredDaysMarker = "CalendarMarkerHundredDays"
  /// 고른 날에 항목이 없을 때 일러스트 (336×336 PNG 알파).
  static let emptyDay = "CalendarEmptyDay"
  /// 월 그리드 섹션 배경 종이 (1024×1024 JPEG, ChatGPT 로 받는 크기 그대로, 흰 무채색이라 `colorMultiply(AppColor.card)` 로 칠한다).
  static let paper = "CalendarPaper"
}
