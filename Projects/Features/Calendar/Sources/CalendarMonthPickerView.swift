import Core
import DesignSystem
import SwiftUI

/// 연월 창 (달 제목을 눌러 여는 popover). 위: [이전 해] · 연도 · [다음 해], 아래: 3열 4줄 달 격자 (펠트 캡슐).
/// 보이는 달은 강조색 캡슐, 그 밖은 옅은 캡슐이다. 연도를 바꾸면 강조가 `appAnimation(.selection)` 으로 옮겨 간다.
/// 배경은 달력 카드와 같은 종이(`CalendarAsset.paper` 를 카드색으로 칠함). 글자 크기 상한이 없어 큰 글자면 창 안에서 스크롤하고,
/// 달 칸 글자는 한 줄로 두고 칸에 맞춰 줄인다.
/// 상태 없음: 연도·열림은 Model 이 들고, 누르면 이벤트 메서드만 부른다.
struct CalendarMonthPickerView: View {
  let model: CalendarModel
  @Environment(\.locale) private var locale

  /// 달 격자 3열.
  private static let columns = 3

  var body: some View {
    ScrollView {
      VStack(spacing: 16) {
        self.yearHeader
        self.monthGrid
      }
      .padding(16)
    }
    .scrollBounceBehavior(.basedOnSize)
    .frame(minWidth: 280)
    .presentationBackground {
      Image(CalendarAsset.paper, bundle: .module)
        .resizable()
        .scaledToFill()
        .colorMultiply(AppColor.card)
        .accessibilityHidden(true)
    }
  }

  /// [이전 해] · 연도 · [다음 해].
  private var yearHeader: some View {
    HStack {
      Button {
        self.model.monthPickerPreviousYearTapped()
      } label: {
        AppImageIcon(.chevronLeft, size: 24, relativeTo: .body)
      }
      .buttonStyle(.appPressable)
      .disabled(!self.model.monthPickerCanGoBack)
      .accessibilityLabel(Text(CalendarText.previousYear))
      Spacer(minLength: 8)
      Text(CalendarText.pickerYearTitle(self.model.monthPickerYear, locale: self.locale))
        .font(.display(.title3))
        .foregroundStyle(AppColor.text)
        .multilineTextAlignment(.center)
        .accessibilityAddTraits(.isHeader)
      Spacer(minLength: 8)
      Button {
        self.model.monthPickerNextYearTapped()
      } label: {
        AppImageIcon(.chevron, size: 24, relativeTo: .body)
      }
      .buttonStyle(.appPressable)
      .disabled(!self.model.monthPickerCanGoForward)
      .accessibilityLabel(Text(CalendarText.nextYear))
    }
  }

  /// 1~12월 3열 4줄.
  private var monthGrid: some View {
    Grid(horizontalSpacing: 8, verticalSpacing: 8) {
      ForEach(0 ..< 12 / Self.columns, id: \.self) { row in
        GridRow {
          ForEach(1 ... Self.columns, id: \.self) { column in
            self.monthButton(row * Self.columns + column)
          }
        }
      }
    }
  }

  private func monthButton(_ month: Int) -> some View {
    let isCurrent = self.model.month.year == self.model.monthPickerYear && self.model.month.month == month
    let title = CalendarMonth(year: self.model.monthPickerYear, month: month)
      .map { CalendarText.monthTitle($0, locale: self.locale) } ?? ""
    return Button {
      self.model.monthPickerMonthTapped(month)
    } label: {
      Text(CalendarText.monthShort(month, locale: self.locale))
        .font(.display(.body))
        .foregroundStyle(isCurrent ? AppColor.onPastel : AppColor.text)
        // 큰 글자에서 "10월" 이 두 줄로 꺾이면 캡슐이 깨져서, 줄바꿈 대신 줄인다 (AX5 시뮬레이터 실행 값).
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 8)
        .padding(.vertical, 10)
        .background(FeltCapsule(fill: isCurrent ? AppColor.accent : AppColor.subtleOnCard))
        .appAnimation(.selection, value: isCurrent)
    }
    .buttonStyle(.appPressable)
    .accessibilityLabel(Text(title))
    .accessibilityAddTraits(isCurrent ? .isSelected : [])
  }
}
