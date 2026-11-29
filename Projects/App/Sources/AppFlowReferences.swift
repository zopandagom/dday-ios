import FolderManagerFeature

/// 관리 모델을 약하게 가리키는 상자. 관리 모델의 콜백이 만들어질 때 모델이 아직 없으므로 이것을 잡는다 (`AppFlow`).
@MainActor
final class WeakFolderManagerReference {
  weak var model: FolderManagerModel?
}

/// `AppFlow` 를 약하게 가리키는 상자. 홈 콜백이 init 중에 만들어지므로 self 대신 이것을 잡는다.
@MainActor
final class WeakAppFlowReference {
  weak var flow: AppFlow?
}
