#if DEBUG
  import Core
  import DesignSystem
  import PhotoInterface
  import SwiftUI

  /// 촬영용 샘플 사진을 앱 저장 형식(`CardPhoto`)으로 만든다. DesignSystem 의 펠트 아이콘·팔레트 색을 SwiftUI
  /// `ImageRenderer` 로 3:2 그림(1200×800px)으로 그리고, 사진 선택과 같은 `PhotoClient.renderCardPhoto` 로 JPEG 두 벌을 만든다.
  /// 이미지 바이트를 꺼내려고 UIKit 을 쓰지 않는다 (App 은 UIKit 을 import 하지 않는다).
  @MainActor
  enum ScreenshotPhotoRenderer {
    /// 실패(그리기 nil·자르기 규칙 없음·JPEG 만들기 실패)면 nil.
    static func cardPhoto(_ spec: ScreenshotPhotoSpec, photoClient: any PhotoClient) async -> CardPhoto? {
      let renderer = ImageRenderer(content: ScreenshotPhotoCanvas(spec: spec))
      renderer.proposedSize = ProposedViewSize(ScreenshotPhotoCanvas.size)
      renderer.scale = 2
      guard let image = renderer.cgImage else { return nil }
      let working = PhotoWorkingImage(image: image)
      guard let crop = working.geometry?.defaultCrop else { return nil }
      return try? await photoClient.renderCardPhoto(from: working, crop: crop)
    }
  }

  /// 600×400pt 그림: 두 팔레트 색 그라데이션 위에 큰 펠트 아이콘(오른쪽 위)과 작은 아이콘. 아래 왼쪽은 카드 글자 자리라 비운다.
  private struct ScreenshotPhotoCanvas: View {
    static let size = CGSize(width: 600, height: 400)

    let spec: ScreenshotPhotoSpec

    var body: some View {
      ZStack {
        LinearGradient(
          colors: [self.spec.startColor.color, self.spec.endColor.color],
          startPoint: .topLeading,
          endPoint: .bottomTrailing
        )
        self.spec.largeIcon.image
          .frame(width: 200, height: 200)
          .position(x: 450, y: 140)
        self.spec.smallIcon.image
          .frame(width: 110, height: 110)
          .position(x: 270, y: 100)
      }
      .frame(width: Self.size.width, height: Self.size.height)
      .environment(\.colorScheme, .light)
    }
  }
#endif
