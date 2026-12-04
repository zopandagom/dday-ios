#if DEBUG
  import DesignSystem
  import SwiftUI

  /// 촬영 모드의 루트. 샘플을 다 채우기 전에는 배경만 그리고(홈이 빈 저장소를 먼저 읽어 빈 목록으로 굳지 않게),
  /// 채운 뒤 앱 루트 화면(`content`)을 그린다. 위젯 장면이면 항목을 읽은 뒤 루트 대신 `ScreenshotWidgetBoard` 를 그린다. 장면 진행은 여기서 한 번 시작한다
  /// (`ScreenshotDriver.start`).
  /// `.task` 는 바뀌지 않는 ZStack 에 붙인다: 조건 가지에 붙으면 화면이 바뀔 때 진행이 취소된다.
  struct ScreenshotHost<Content: View>: View {
    let driver: ScreenshotDriver
    let flow: AppFlow
    @ViewBuilder let content: () -> Content

    var body: some View {
      ZStack {
        if let widgetBoard = self.driver.widgetBoard {
          ScreenshotWidgetBoard(content: widgetBoard)
        } else if self.driver.isSeeded {
          self.content()
        } else {
          AppColor.background
            .ignoresSafeArea()
        }
      }
      .task {
        await self.driver.start(flow: self.flow)
      }
    }
  }
#endif
