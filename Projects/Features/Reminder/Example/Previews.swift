import Foundation
import SwiftUI

/// 시나리오 하나를 고른 화면. 나타날 때 `appLaunched`(`requestsAuthorization` 이면 디데이 변경(권한 요청))를 한 번 보낸다.
/// `opensBeforeSubscribing` 이면 그 전에(구독 전에) 그 디데이 알림 탭을 흉내 내 보관된 탭이 구독하자마자 판단되는 것을 보인다.
private struct ExamplePreviewHost: View {
  @State private var session: ExampleSession
  private let requestsAuthorization: Bool

  init(_ scenario: ExampleScenario, requestsAuthorization: Bool = false, opensBeforeSubscribing dDayID: UUID? = nil) {
    let session = ExampleSession(scenario: scenario)
    if let dDayID {
      session.openTapped(dDayID: dDayID)
    }
    self._session = State(initialValue: session)
    self.requestsAuthorization = requestsAuthorization
  }

  var body: some View {
    NavigationStack {
      List {
        ExampleSessionSections(session: self.session)
      }
      .navigationTitle(self.session.scenario.title)
    }
    .task {
      if self.requestsAuthorization {
        await self.session.send { await $0.dDaysChanged(requestAuthorizationIfNeeded: true) }
      } else {
        await self.session.send { await $0.appLaunched() }
      }
    }
  }
}

#Preview("허용 목록") {
  ExamplePreviewHost(.allowed)
}

#Preview("거부 빈 목록") {
  ExamplePreviewHost(.denied)
}

#Preview("미결정 → 요청 전") {
  ExamplePreviewHost(.notDeterminedThenAllow)
}

#Preview("미결정 → 요청 뒤 허용") {
  ExamplePreviewHost(.notDeterminedThenAllow, requestsAuthorization: true)
}

#Preview("예약 실패") {
  ExamplePreviewHost(.scheduleFailed)
}

#Preview("첨부 실패") {
  ExamplePreviewHost(.attachmentFailed)
}

#Preview("알림 탭 판단") {
  ExamplePreviewHost(.allowed, opensBeforeSubscribing: ExampleDDays.id(1))
}
