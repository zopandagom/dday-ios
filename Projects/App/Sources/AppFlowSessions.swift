import CalendarFeature
import Core
import DDayEditorFeature
import FolderManagerFeature
import Foundation
import HomeFeature
import OnboardingFeature

// 화면 흐름의 세션 값 타입. `AppFlow` 가 길어져(file_length) 상태·전이 코드와 나눠 둔다.
extension AppFlow {
  /// 떠 있는 편집 시트 하나. id 는 `DDayEditorPresentation` 이 돌려준 세션 id 다.
  /// `sharedContent` 는 받은 공유 링크로 열었을 때 그 내용 (같은 링크가 또 오면 거른다, `ShareLinkInbox`).
  struct EditorSession: Identifiable {
    let id: UUID
    let model: DDayEditorModel
    let sharedContent: DDayShareContent?
  }

  /// 떠 있는 상세 화면 하나. `==`·`hash` 는 세션 id 만 본다 (모델이 바뀌어도 같은 push 로 본다).
  struct DetailSession: Identifiable, Hashable {
    let id: UUID
    let model: DDayDetailModel

    static func == (lhs: Self, rhs: Self) -> Bool {
      lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
      hasher.combine(self.id)
    }
  }

  /// 떠 있는 달력 화면 하나 (홈 위 push). `==`·`hash` 는 세션 id 만 본다 (DetailSession 과 같다).
  struct CalendarSession: Identifiable, Hashable {
    let id: UUID
    let model: CalendarModel

    static func == (lhs: Self, rhs: Self) -> Bool {
      lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
      hasher.combine(self.id)
    }
  }

  /// 떠 있는 폴더 관리 시트 하나. id 는 `FolderManagerPresentation` 이 돌려준 세션 id 다.
  struct FolderManagerSession: Identifiable {
    let id: UUID
    let model: FolderManagerModel
  }

  /// 관리 시트 안에 push 된 폴더 폼 하나. `==`·`hash` 는 세션 id 만 본다 (DetailSession 과 같다).
  struct FolderFormSession: Identifiable, Hashable {
    let id: UUID
    let model: FolderFormModel

    static func == (lhs: Self, rhs: Self) -> Bool {
      lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
      hasher.combine(self.id)
    }
  }

  /// 첫 실행 안내 하나 (홈 위 덮개). id 는 결과가 지금 세션의 것인지 보려고 init 에서 만든다.
  struct OnboardingSession {
    let id: UUID
    let model: OnboardingModel
  }
}
