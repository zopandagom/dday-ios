import AppIntents
import Core
import DDayStoreInterface
import DesignSystem
import SwiftUI
import WidgetKit

/// 달력 위젯(크게) 한 항목의 화면: 머리줄(◀ 보는 달 제목(주아) ▶), 요일 머리(일요일 시작), 4~6주 7열 칸.
/// 그리드 아래 목록은 없다(사용자 결정). 머리줄 ◀·▶ 는 `Button(intent: turnIntent(.previous/.next))`, 보는 달이 이번 달이
/// 아니면 제목도 버튼(`.thisMonth`, 제목 옆 오늘 아이콘)이다. 범위 끝에서는 그 버튼 대신 같은 크기 빈 칸. 버튼은 앱을 열지 않는다.
/// intent 는 확장이 만든다(AppIntents 계열은 확장에 둔다, docs/PRODUCT.md §2 "위젯").
/// 칸: 날짜 숫자, 오늘(보는 달에 있을 때만)이면 펠트 원(`AppColor.accent`, `widgetAccentable`), 아래 폴더 색 펠트 점 최대 3개.
/// 앞뒤 달 칸은 빈 칸. 칸마다 `Link(DDayWidgetLink.calendarURL(day))` 로 앱 달력의 그 날(보는 달의 날짜),
/// 칸 밖(이번 달 제목 포함)은 위젯 전체 `widgetURL` 로 오늘.
/// 큰 글자: 그리드는 앱 달력과 같이 `dynamicTypeSize(...xxxLarge)` 상한. 열 수 없음이면 `DDayWidgetMessageView`.
/// `containerBackground(for: .widget)`(기본 카드)는 이 맨 바깥 한 곳에서 모든 갈래에 붙인다. 상태 없음.
public struct CalendarWidgetView<TurnIntent: AppIntent>: View {
  let entry: CalendarWidgetEntry
  let family: WidgetFamily
  let turnIntent: (CalendarWidgetTurn) -> TurnIntent

  public init(
    entry: CalendarWidgetEntry,
    family: WidgetFamily,
    turnIntent: @escaping (CalendarWidgetTurn) -> TurnIntent
  ) {
    self.entry = entry
    self.family = family
    self.turnIntent = turnIntent
  }

  public var body: some View {
    Group {
      switch self.entry.state {
      case let .calendar(content):
        CalendarWidgetGrid(content: content, turnIntent: self.turnIntent)
      case let .unavailable(reason):
        DDayWidgetMessageView(reason: reason, family: self.family)
      }
    }
    .widgetURL(self.url)
    .containerBackground(for: .widget) {
      AppColor.card
    }
  }

  private var url: URL? {
    guard case let .calendar(content) = self.entry.state else { return nil }
    return DDayWidgetLink.calendarURL(day: content.today)
  }
}

/// 머리줄·요일 머리·주 칸들.
struct CalendarWidgetGrid<TurnIntent: AppIntent>: View {
  let content: CalendarWidgetContent
  let turnIntent: (CalendarWidgetTurn) -> TurnIntent
  @Environment(\.widgetRenderingMode) private var renderingMode
  @Environment(\.locale) private var locale

  var body: some View {
    VStack(spacing: 6) {
      CalendarWidgetHeader(content: self.content, turnIntent: self.turnIntent)
      HStack(spacing: 0) {
        ForEach(Array(WidgetText.weekdays.enumerated()), id: \.offset) { _, weekday in
          Text(weekday)
            .font(.readable(.caption))
            .frame(maxWidth: .infinity)
            .opacity(0.7)
        }
      }
      .accessibilityHidden(true)
      VStack(spacing: 2) {
        ForEach(Array(self.content.weeks.enumerated()), id: \.offset) { _, week in
          HStack(spacing: 0) {
            ForEach(Array(week.enumerated()), id: \.offset) { _, day in
              if let day, let url = DDayWidgetLink.calendarURL(day: day.day) {
                Link(destination: url) {
                  CalendarWidgetDayCell(day: day)
                }
                .accessibilityLabel(WidgetText.dayAccessibilityLabel(day, locale: self.locale))
              } else if let day {
                // 주소를 만들 수 없으면 칸만 그린다 (누르면 위젯 전체 `widgetURL`)
                CalendarWidgetDayCell(day: day)
                  .accessibilityLabel(WidgetText.dayAccessibilityLabel(day, locale: self.locale))
              } else {
                Color.clear
                  .frame(maxWidth: .infinity, maxHeight: .infinity)
              }
            }
          }
          .frame(maxHeight: .infinity)
        }
      }
    }
    .foregroundStyle(WidgetTextStyle.onCard.style(self.renderingMode))
    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    .padding(16)
  }
}

/// 머리줄: ◀ · 보는 달 제목 · ▶. 범위 끝이면 그 버튼 자리에 같은 크기 빈 칸(누르면 `widgetURL`).
/// 제목은 이번 달이면 글자(머리 trait), 아니면 이번 달로 가는 버튼(제목 + 오늘 아이콘). 상태 없음.
struct CalendarWidgetHeader<TurnIntent: AppIntent>: View {
  let content: CalendarWidgetContent
  let turnIntent: (CalendarWidgetTurn) -> TurnIntent
  @Environment(\.locale) private var locale

  var body: some View {
    HStack(spacing: 0) {
      self.turnButton(
        .previous,
        image: .chevronLeft,
        label: WidgetText.previousMonth,
        isShown: self.content.canShowPreviousMonth
      )
      Spacer(minLength: 4)
      self.title
      Spacer(minLength: 4)
      self.turnButton(.next, image: .chevron, label: WidgetText.nextMonth, isShown: self.content.canShowNextMonth)
    }
  }

  @ViewBuilder
  private var title: some View {
    let monthTitle = WidgetText.monthTitle(self.content.month, locale: self.locale)
    if self.content.isShowingThisMonth {
      Text(verbatim: monthTitle)
        .font(.display(.headline))
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .accessibilityAddTraits(.isHeader)
    } else {
      Button(intent: self.turnIntent(.thisMonth)) {
        HStack(spacing: 4) {
          Text(verbatim: monthTitle)
            .font(.display(.headline))
            .lineLimit(1)
            .minimumScaleFactor(0.8)
          AppImageIcon(.today, size: 16, relativeTo: .headline)
            .accessibilityHidden(true)
        }
      }
      .buttonStyle(.plain)
      .accessibilityLabel(WidgetText.backToThisMonthLabel(self.content.month, locale: self.locale))
      .accessibilityAddTraits(.isHeader)
    }
  }

  @ViewBuilder
  private func turnButton(
    _ turn: CalendarWidgetTurn,
    image: AppImage,
    label: LocalizedStringResource,
    isShown: Bool
  ) -> some View {
    if isShown {
      Button(intent: self.turnIntent(turn)) {
        AppImageIcon(image, size: 20, relativeTo: .headline)
          .frame(minWidth: 44, minHeight: 32)
          .contentShape(.rect)
      }
      .buttonStyle(.plain)
      .accessibilityLabel(Text(label))
    } else {
      Color.clear
        .frame(width: 44, height: 32)
        .accessibilityHidden(true)
    }
  }
}

/// 날짜 칸 하나: 숫자(오늘이면 펠트 원 위) + 점 줄(점이 없어도 같은 높이). 점은 장식이라 VoiceOver 가 읽지 않는다
/// (칸 Link 의 라벨이 날짜·오늘·개수를 말한다). 상태 없음.
struct CalendarWidgetDayCell: View {
  let day: CalendarWidgetDay
  @Environment(\.widgetRenderingMode) private var renderingMode

  @ScaledMetric(relativeTo: .subheadline) private var circleSide: CGFloat = 26
  @ScaledMetric(relativeTo: .caption2) private var dotSide: CGFloat = 5

  var body: some View {
    VStack(spacing: 2) {
      Text(String(self.day.day.day))
        .font(.readable(.subheadline))
        .foregroundStyle(self.numberStyle)
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .frame(width: self.circleSide, height: self.circleSide)
        .background {
          if self.day.isToday {
            FeltCircle(fill: AppColor.accent)
              .widgetAccentable()
          }
        }
      HStack(spacing: 2) {
        ForEach(Array(self.day.dots.enumerated()), id: \.offset) { _, color in
          FeltCircle(fill: color.color)
            .frame(width: self.dotSide, height: self.dotSide)
        }
      }
      .frame(height: self.dotSide)
      .accessibilityHidden(true)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .contentShape(.rect)
  }

  /// 오늘 숫자는 펠트 원 위라 원래 색 모드에서 `AppColor.onPastel`, 그 밖은 그리드 글자색을 따른다.
  private var numberStyle: AnyShapeStyle {
    guard self.day.isToday, self.renderingMode == .fullColor else { return AnyShapeStyle(.foreground) }
    return AnyShapeStyle(AppColor.onPastel)
  }
}
