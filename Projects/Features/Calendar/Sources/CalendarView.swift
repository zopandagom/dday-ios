import Combine
import Core
import DesignSystem
import SwiftUI

/// 달력 화면. 상태를 읽어 그리기만 하고, 사용자 동작·앱 상태 변화는 Model 의 이벤트 메서드로 넘긴다.
/// NavigationStack·항목을 눌렀을 때의 상세 목적지는 App·Example 이 붙인다 (HomeView 와 같다).
/// - 섹션 1: 월 머리([이전 달]·달 제목·[다음 달]) + 요일 머리(일요일 시작) + 날짜 칸(`CalendarDayCell`). 종이 질감 배경
///   (`CalendarAsset.paper` 를 카드색으로 칠함). 요일 머리·날짜 칸만 글자 크기 상한(기본 최대 xxxLarge)이 있다:
///   7열 칸 너비(iPhone 17 약 44pt)보다 AX 크기 숫자·원이 커서 칸을 넘기 때문이고, 정보는 칸 VoiceOver 라벨과 아래 목록에 다 있다.
/// - 섹션 2: 고른 날 머리 + 항목(`CalendarEntryRow`, 누르면 `entryTapped`) 또는 빈 상태(`CalendarEmptyDayView`).
/// - 툴바 [오늘]: 오늘의 달·오늘로.
/// 움직임: 달 넘김(이전·다음 달·[오늘])은 애니메이션 없이 바로 바뀐다(달이 바뀐 차례만 `transaction(value: month)` 로 끈다).
/// 같은 달 안에서 고른 날 원은 `appAnimation(.selection)`, 항목 목록은 `.list` 다 (동작 줄이기를 따른다).
public struct CalendarView: View {
  let model: CalendarModel
  @Environment(\.scenePhase) private var scenePhase
  @Environment(\.locale) private var locale
  /// 날짜 칸 하나의 너비 (그리드 너비에서 잰다). 날짜 원 지름이 칸을 넘지 않게 자르는 데 쓴다.
  @State private var cellWidth: CGFloat = 44

  /// 칸 사이 간격.
  private static let columnSpacing: CGFloat = 4

  public init(model: CalendarModel) {
    self.model = model
  }

  public var body: some View {
    List {
      Section {
        VStack(spacing: 12) {
          self.monthHeader
          self.grid
        }
        .padding(.vertical, 8)
        .listRowBackground(
          Image(CalendarAsset.paper, bundle: .module)
            .resizable()
            .scaledToFill()
            .colorMultiply(AppColor.card)
            .accessibilityHidden(true)
        )
      }

      Section {
        if self.model.selectedEntries.isEmpty {
          CalendarEmptyDayView()
            .listRowBackground(Color.clear)
        } else {
          ForEach(self.model.selectedEntries) { entry in
            Button {
              self.model.entryTapped(dDayID: entry.id)
            } label: {
              CalendarEntryRow(entry: entry)
            }
            .buttonStyle(.appPressable)
            .appRowBackground()
          }
        }
      } header: {
        Text(CalendarText.dayHeader(self.model.selectedDay, locale: self.locale))
          .font(.display(.headline))
          .foregroundStyle(AppColor.text)
          .textCase(nil)
      }
    }
    .listStyle(.insetGrouped)
    // 달이 바뀐 차례(이전·다음 달·[오늘])에는 고른 날 머리·항목도 바로 바꾼다. 아래 `.list` 보다 안쪽이라 그것을 덮는다.
    .transaction(value: self.model.month) { $0.animation = nil }
    .appAnimation(.list, value: self.model.selectedEntries.map(\.id))
    .appScreenBackground()
    .navigationTitle(Text(CalendarText.title))
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      ToolbarItem(placement: .primaryAction) {
        Button {
          self.model.todayButtonTapped()
        } label: {
          Text(CalendarText.today)
            .font(.display(.body))
        }
      }
    }
    .onChange(of: self.scenePhase) { _, phase in
      if phase == .active {
        self.model.sceneBecameActive()
      }
    }
    .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: DispatchQueue.main)) { _ in
      self.model.calendarDayChanged()
    }
    .onReceive(
      NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange).receive(on: DispatchQueue.main)
    ) { _ in
      self.model.calendarDayChanged()
    }
  }

  /// [이전 달] · 달 제목 · [다음 달]. 글자 크기 상한 없음 (제목은 줄바꿈).
  private var monthHeader: some View {
    HStack {
      Button {
        self.model.previousMonthTapped()
      } label: {
        AppImageIcon(.chevronLeft, size: 24, relativeTo: .body)
      }
      .buttonStyle(.appPressable)
      .accessibilityLabel(Text(CalendarText.previousMonth))
      Spacer(minLength: 8)
      Text(CalendarText.monthTitle(self.model.month, locale: self.locale))
        .font(.display(.title3))
        .multilineTextAlignment(.center)
        .accessibilityAddTraits(.isHeader)
      Spacer(minLength: 8)
      Button {
        self.model.nextMonthTapped()
      } label: {
        AppImageIcon(.chevron, size: 24, relativeTo: .body)
      }
      .buttonStyle(.appPressable)
      .accessibilityLabel(Text(CalendarText.nextMonth))
    }
  }

  /// 요일 머리 + 날짜 칸 (일요일 시작 7열, 그 달을 덮는 주만).
  private var grid: some View {
    Grid(horizontalSpacing: Self.columnSpacing, verticalSpacing: 6) {
      GridRow {
        ForEach(Array(CalendarText.weekdays.enumerated()), id: \.offset) { _, weekday in
          Text(weekday)
            .font(.readable(.caption))
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity)
        }
      }
      .accessibilityHidden(true)
      ForEach(Array(self.model.grid.weeks.enumerated()), id: \.offset) { _, week in
        GridRow {
          ForEach(Array(week.enumerated()), id: \.offset) { _, day in
            self.cell(day)
          }
        }
      }
    }
    .onGeometryChange(for: CGFloat.self) { proxy in
      proxy.size.width
    } action: { width in
      self.cellWidth = max(0, (width - Self.columnSpacing * 6) / 7)
    }
    // 달 넘김은 고른 날도 함께 바뀌어 `.selection`·바깥 `.list` 가 그리드 전체(주 줄 추가·삭제, 원·점)를 움직이므로,
    // 달이 바뀐 차례에만 애니메이션을 없앤다. 같은 달 안에서 날짜를 고를 때는 그대로 `.selection` 이다.
    .transaction(value: self.model.month) { $0.animation = nil }
    .appAnimation(.selection, value: self.model.selectedDay)
    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
  }

  @ViewBuilder
  private func cell(_ day: CalendarDay?) -> some View {
    if let day {
      let entries = self.model.entriesByDay[day] ?? []
      let isToday = day == self.model.today
      Button {
        self.model.daySelected(day)
      } label: {
        CalendarDayCell(
          day: day,
          dotColors: entries.prefix(3).map { $0.folder?.color.color ?? FolderColor.cloud.color },
          isSelected: day == self.model.selectedDay,
          isToday: isToday,
          maxCircleSide: self.cellWidth - 4
        )
      }
      .buttonStyle(.appPressable)
      .accessibilityLabel(
        CalendarText.dayAccessibilityLabel(day, entryCount: entries.count, isToday: isToday, locale: self.locale)
      )
      .accessibilityAddTraits(day == self.model.selectedDay ? .isSelected : [])
    } else {
      // 앞뒤 달 빈 칸: 같은 너비, 높이는 그 주의 날짜 칸을 따른다.
      Color.clear
        .frame(maxWidth: .infinity)
        .gridCellUnsizedAxes(.vertical)
        .accessibilityHidden(true)
    }
  }
}
