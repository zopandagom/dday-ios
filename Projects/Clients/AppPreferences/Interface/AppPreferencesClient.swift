/// 기기에 남기는 작은 앱 설정 값(첫 실행 안내 표시·달력 음력 보기. 달력 위젯이 넘겨 둔 달은 `CalendarWidgetMonthStore`). 저장소(SwiftData) 밖의 작은 표시라 동기이고 실패가
/// 없다.
/// 앱을 지우면 함께 지워진다. 사용자 데이터가 아니다.
///
/// 비동기·actor 가 아닌 것은 App 이 시작할 때(init) 동기로 읽어 첫 화면(첫 실행 안내 덮개)을 정하고,
/// 달력 모델도 만들 때 동기로 한 번 읽어 처음 화면을 정하기 때문이다. 메서드에 격리가 없어 `@MainActor` 에서 바로 부른다.
/// 쓰기는 실패를 돌려주지 않는다: 드물게 쓰기가 사라지면 다음 실행에 이전 값으로 보인다(데이터 손실 아님).
///
/// 앱과 위젯 확장이 각자 Impl 을 만들어 쓴다. 확장이 만든 Impl 은 확장 자기 저장 공간(그 프로세스의 `.standard`)이고
/// 앱 값과 섞이지 않는다. 확장은 달력 위젯이 넘겨 둔 달(`CalendarWidgetMonthStore`)만 부르고, 이 프로토콜의
/// 첫 실행 안내·음력 보기는 부르지 않는다. 앱은 `CalendarWidgetMonthStore` 를 부르지 않는다.
public protocol AppPreferencesClient: Sendable {
  /// 첫 실행 안내를 ③장 버튼으로 끝낸 적이 있음. 처음(쓴 적 없음) false.
  func hasCompletedOnboarding() -> Bool
  /// 첫 실행 안내를 끝냈다고 남긴다. 여러 번 불러도 같다.
  func markOnboardingCompleted()
  /// 달력 [음력 보기] 를 켜 두었음. 처음(쓴 적 없음) false (기본 꺼짐).
  func showsLunarInCalendar() -> Bool
  /// 달력 [음력 보기] 켬/끔을 남긴다. 다음 실행에도 이 값으로 시작한다.
  func setShowsLunarInCalendar(_ isOn: Bool)
}
