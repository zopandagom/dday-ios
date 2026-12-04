#if DEBUG
  import AppIntents
  import Core
  import DesignSystem
  import SwiftUI
  import WidgetFeature
  import WidgetKit

  /// 위젯 장면이 그릴 항목 (`ScreenshotDriver` 가 위젯 로더로 읽는다).
  struct ScreenshotWidgetBoardContent {
    /// 칸마다 디데이 위젯 항목 (모든 칸이 있다, 사진 있음).
    let dDays: [ScreenshotWidgetSlot: DDayWidgetEntry]
    /// 달력 위젯(크게) 항목 (전체 폴더·이번 달).
    let calendar: CalendarWidgetEntry
  }

  /// 위젯 장면: 홈 화면을 흉내 낸 파스텔 바탕 위에 WidgetFeature 의 실제 위젯 View 를 위젯 크기 칸으로 놓는다
  /// (작게 둘 → 중간 → 달력 크게). 시뮬레이터 홈 화면에 위젯을 자동으로 올릴 수 없어 앱 안에서 그린다.
  /// 칸 크기는 iPhone 17 Pro Max 기준 근사값(WidgetFeature Example 과 같다: 작게 170, 중간 364×170, 크게 364×382).
  /// 앱 안에서는 `containerBackground(for: .widget)` 가 그려지지 않아 칸 뒤에 같은 바탕을 깐다(Example 과 같은 규칙).
  /// 상태 막대는 촬영 스크립트가 고정한 시스템 막대가 그대로 보인다.
  struct ScreenshotWidgetBoard: View {
    let content: ScreenshotWidgetBoardContent

    private static let smallSide: CGFloat = 170
    private static let wideWidth: CGFloat = 364
    private static let largeHeight: CGFloat = 382
    private static let spacing: CGFloat = 24
    private static let cornerRadius: CGFloat = 26

    var body: some View {
      VStack(spacing: Self.spacing) {
        HStack(spacing: Self.wideWidth - Self.smallSide * 2) {
          self.dDayWidget(.leadingSmall, family: .systemSmall, width: Self.smallSide)
          self.dDayWidget(.trailingSmall, family: .systemSmall, width: Self.smallSide)
        }
        self.dDayWidget(.medium, family: .systemMedium, width: Self.wideWidth)
        self.cell(width: Self.wideWidth, height: Self.largeHeight, background: AppColor.card) {
          CalendarWidgetView(entry: self.content.calendar, family: .systemLarge) { _ in
            ScreenshotCalendarTurnIntent()
          }
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .background {
        LinearGradient(
          colors: [FolderColor.lavender.color, FolderColor.cherryBlossom.color, FolderColor.peach.color],
          startPoint: .topLeading,
          endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
      }
      .environment(\.colorScheme, .light)
    }

    @ViewBuilder
    private func dDayWidget(_ slot: ScreenshotWidgetSlot, family: WidgetFamily, width: CGFloat) -> some View {
      if let entry = self.content.dDays[slot] {
        self.cell(width: width, height: Self.smallSide, background: Self.background(entry, family)) {
          DDayWidgetView(entry: entry, family: family)
        }
      }
    }

    private func cell(
      width: CGFloat,
      height: CGFloat,
      background: Color,
      @ViewBuilder content: () -> some View
    ) -> some View {
      content()
        .frame(width: width, height: height)
        .background(background)
        .clipShape(RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous))
        .shadow(color: AppColor.text.opacity(0.12), radius: 12, y: 4)
    }

    /// `DDayWidgetView` 의 `containerBackground` 와 같은 바탕 (앱 안에서는 그려지지 않아 흉내 낸다).
    private static func background(_ entry: DDayWidgetEntry, _ family: WidgetFamily) -> Color {
      if family == .systemSmall, case let .dDay(item) = entry.content, item.photo == nil, let folder = item.folder {
        return folder.color.color
      }
      return AppColor.card
    }
  }

  /// 촬영용 달력 머리줄 버튼 intent: 아무것도 하지 않는다 (실제 넘김은 위젯 확장 `CalendarWidgetTurnIntent`).
  /// 개발용 문구라 카탈로그 밖.
  struct ScreenshotCalendarTurnIntent: AppIntent {
    static let title: LocalizedStringResource = "Screenshot turn"
    static let isDiscoverable = false

    func perform() async throws -> some IntentResult {
      .result()
    }
  }
#endif
