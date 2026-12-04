import Core
import DDayStoreInterface
import DesignSystem
import SwiftUI
import WidgetKit

/// 잠금 화면 원형: 시스템 원 바탕(`AccessoryWidgetBackground`) 위 카운트(크게) + 제목(작게, 1줄). 가리지 않는다. 상태 없음.
struct DDayCircularWidgetView: View {
  let item: DDayWidgetItem
  @Environment(\.locale) private var locale

  var body: some View {
    ZStack {
      AccessoryWidgetBackground()
      VStack(spacing: 0) {
        Text(WidgetText.count(self.item.status.label))
          .font(.display(.headline))
          .lineLimit(1)
          .minimumScaleFactor(0.5)
          .widgetAccentable()
        // 사용자 입력 그대로 (문구 키로 쓰지 않는다)
        Text(verbatim: self.item.dDay.title)
          .font(.readable(.caption2))
          .lineLimit(1)
          .minimumScaleFactor(0.7)
      }
      .padding(.horizontal, 6)
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(WidgetText.accessibilityLabel(self.item, locale: self.locale))
  }
}

/// 잠금 화면 직사각형: 제목 / 카운트 / 날짜. 가리지 않는다. 상태 없음.
struct DDayRectangularWidgetView: View {
  let item: DDayWidgetItem
  @Environment(\.locale) private var locale

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      // 사용자 입력 그대로 (문구 키로 쓰지 않는다)
      Text(verbatim: self.item.dDay.title)
        .font(.display(.headline))
        .lineLimit(1)
      Text(WidgetText.count(self.item.status.label))
        .font(.display(.title3))
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .widgetAccentable()
      Text(verbatim: WidgetText.dateText(self.item.status.date, locale: self.locale))
        .font(.readable(.caption))
        .lineLimit(1)
        .minimumScaleFactor(0.7)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(WidgetText.accessibilityLabel(self.item, locale: self.locale))
  }
}

/// 잠금 화면 인라인: 글자 한 줄 "제목 D-3" (시스템 글꼴로 그려진다). 잠긴 상태에서도 그대로. 상태 없음.
struct DDayInlineWidgetView: View {
  let item: DDayWidgetItem
  @Environment(\.locale) private var locale

  var body: some View {
    Text(verbatim: WidgetText.inlineText(self.item, locale: self.locale))
  }
}

/// 빈 상태·실패 화면. 작게·중간·크게는 기본 카드 위 제목(주아) + 안내 한 줄(있으면), 잠금 화면 원형은 "—",
/// 직사각형은 제목 한 줄, 인라인은 앱 이름. 바탕은 맨 바깥(`DDayWidgetView`·`CalendarWidgetView`)이 붙인다. 상태 없음.
struct DDayWidgetMessageView: View {
  let title: LocalizedStringResource
  let message: LocalizedStringResource?
  let family: WidgetFamily
  @Environment(\.widgetRenderingMode) private var renderingMode

  /// 디데이 위젯의 빈 상태 (`.dDay` 를 넘기면 제목만 앱 이름).
  init(content: DDayWidgetContent, family: WidgetFamily) {
    let text = WidgetText.message(for: content)
    self.title = text?.title ?? WidgetText.appName
    self.message = text?.message
    self.family = family
  }

  /// 저장소를 열 수 없음 (달력 위젯도 쓴다).
  init(reason: DDayWidgetContent.UnavailableReason, family: WidgetFamily) {
    let text = WidgetText.message(for: reason)
    self.title = text.title
    self.message = text.message
    self.family = family
  }

  var body: some View {
    switch self.family {
    case .accessoryCircular:
      ZStack {
        AccessoryWidgetBackground()
        Text(WidgetText.noValue)
          .font(.display(.title3))
      }
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(self.title)
    case .accessoryRectangular:
      Text(self.title)
        .font(.readable(.footnote))
        .lineLimit(2)
        .minimumScaleFactor(0.8)
        .frame(maxWidth: .infinity, alignment: .leading)
    case .accessoryInline:
      Text(WidgetText.appName)
    default:
      VStack(spacing: 6) {
        Text(self.title)
          .font(.display(.headline))
          .multilineTextAlignment(.center)
          .lineLimit(3)
          .minimumScaleFactor(0.8)
        if let message = self.message {
          Text(message)
            .font(.readable(.footnote))
            .multilineTextAlignment(.center)
            .lineLimit(3)
            .minimumScaleFactor(0.8)
            .opacity(0.8)
        }
      }
      .foregroundStyle(WidgetTextStyle.onCard.style(self.renderingMode))
      .padding(16)
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .accessibilityElement(children: .combine)
    }
  }
}
