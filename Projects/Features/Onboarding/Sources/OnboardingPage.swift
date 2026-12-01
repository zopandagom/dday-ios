/// 첫 실행 안내의 장. 순서 = rawValue (① 디데이·사진, ② 폴더·약속, ③ 알림).
public enum OnboardingPage: Int, CaseIterable, Hashable, Sendable {
  case dDays
  case folders
  case notifications

  /// 다음 장. 마지막 장이면 nil.
  var next: OnboardingPage? {
    OnboardingPage(rawValue: self.rawValue + 1)
  }
}

/// 안내를 끝낸 방법. App 은 어느 쪽이든 표시를 쓰고 덮개를 내린다.
public enum OnboardingOutcome: Equatable, Sendable {
  /// [알림 받기] (권한이 nil·미결정일 때): App 이 표시를 쓰고 덮개를 내린 뒤 권한 요청 회차를 부른다.
  case requestNotifications
  /// [나중에]·[시작하기] (또는 [알림 받기] 를 누른 차례에 권한이 이미 정해짐): 표시를 쓰고 덮개만 내린다.
  case done
}
