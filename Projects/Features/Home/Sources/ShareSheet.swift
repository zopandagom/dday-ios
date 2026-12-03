import LinkPresentation
import SwiftUI
import UIKit

/// 디데이 상세의 공유 시트 내용: iOS 공유 시트(`UIActivityViewController`)에 공유 링크 하나를 넘긴다. 상태 없음.
/// 상세 View 가 모델 상태(`DDayDetailModel.isSharePresented`)로 띄운 SwiftUI 시트 안에 둔다 (`DDayDetailModel+Share.swift`).
///
/// - 미리보기 메타데이터는 제목만 준다 (`LPLinkMetadata`, 이미지·아이콘 없음). 디데이 사진을 넣으면 메시지 앱이 그 그림을
///   미리보기로 보낼 수 있어서이고, 메타데이터를 주지 않으면 공유 시트가 미리보기를 만들려고 페이지를 직접 가져올 수 있어서
///   (확인하지 않은 동작) 준다.
/// - 공유 시트가 끝나면(완료·취소) `onFinished` 를 부른다. 완료 핸들러는 UIKit 이 메인 스레드에서 부르지만 MainActor 격리가
///   아니라서 `MainActor.assumeIsolated` 로 같은 차례에 넘긴다 (`Task` 로 미루면 시트 바인딩과 순서가 바뀔 수 있다).
struct ShareSheet: UIViewControllerRepresentable {
  let url: URL
  let title: String
  let onFinished: @MainActor () -> Void

  func makeCoordinator() -> Coordinator {
    Coordinator(onFinished: self.onFinished)
  }

  func makeUIViewController(context: Context) -> UIActivityViewController {
    let controller = UIActivityViewController(
      activityItems: [ShareLinkItemSource(url: self.url, title: self.title)],
      applicationActivities: nil
    )
    let coordinator = context.coordinator
    controller.completionWithItemsHandler = { _, _, _, _ in
      MainActor.assumeIsolated {
        coordinator.onFinished()
      }
    }
    return controller
  }

  func updateUIViewController(_ controller: UIActivityViewController, context: Context) {
    context.coordinator.onFinished = self.onFinished
  }

  /// 완료 핸들러가 부를 마지막 `onFinished` 를 둔다 (View 가 다시 그려지면 바뀐다).
  @MainActor
  final class Coordinator {
    var onFinished: @MainActor () -> Void

    init(onFinished: @escaping @MainActor () -> Void) {
      self.onFinished = onFinished
    }
  }
}

/// 공유 시트에 넘기는 항목: 링크(URL)와 제목만 든 미리보기 메타데이터.
private final class ShareLinkItemSource: NSObject, UIActivityItemSource {
  private let url: URL
  private let title: String

  init(url: URL, title: String) {
    self.url = url
    self.title = title
  }

  func activityViewControllerPlaceholderItem(_: UIActivityViewController) -> Any {
    self.url
  }

  func activityViewController(_: UIActivityViewController, itemForActivityType _: UIActivity.ActivityType?) -> Any? {
    self.url
  }

  func activityViewControllerLinkMetadata(_: UIActivityViewController) -> LPLinkMetadata? {
    let metadata = LPLinkMetadata()
    metadata.originalURL = self.url
    metadata.url = self.url
    metadata.title = self.title
    return metadata
  }
}
