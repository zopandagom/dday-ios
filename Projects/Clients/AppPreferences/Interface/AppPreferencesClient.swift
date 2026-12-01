/// 기기에 남기는 앱 설정 값. 저장소(SwiftData) 밖의 작은 표시라 동기이고 실패가 없다.
/// 앱을 지우면 함께 지워진다. 사용자 데이터가 아니다.
///
/// 비동기·actor 가 아닌 것은 App 이 시작할 때(init) 동기로 읽어 첫 화면(첫 실행 안내 덮개)을 정하기 때문이다.
/// 메서드에 격리가 없어 `@MainActor` 에서 바로 부른다.
public protocol AppPreferencesClient: Sendable {
  /// 첫 실행 안내를 ③장 버튼으로 끝낸 적이 있음. 처음(쓴 적 없음) false.
  func hasCompletedOnboarding() -> Bool
  /// 첫 실행 안내를 끝냈다고 남긴다. 여러 번 불러도 같다.
  func markOnboardingCompleted()
}
