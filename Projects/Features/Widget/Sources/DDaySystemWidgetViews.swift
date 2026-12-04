import Core
import DDayStoreInterface
import DesignSystem
import SwiftUI
import WidgetKit

/// 작게 (사진 액자): 사진을 꽉 채우고 아래 어두운 그라데이션 위에 제목(주아, 1줄)·카운트(주아 큰 글자)와
/// 중간과 같은 정보 줄(`DDayWidgetDetailLines`: 날짜 / 다음 기념일 / 나이, 작은 글자).
/// 사진이 없으면 바탕(폴더 색, 미분류는 기본 카드, `DDayWidgetView` 가 붙인다) 오른쪽 위 작은 폴더 아이콘, 글자는 그라데이션 없이.
/// 틴트·투명(`.accented`)·잠금 화면 렌더링에서는 그라데이션을 빼고 글자를 계층 스타일로 둔다. 카운트는 `widgetAccentable`.
/// 바탕(`containerBackground`)은 붙이지 않는다 (맨 바깥 한 곳). 상태 없음.
struct DDaySmallWidgetView: View {
  let item: DDayWidgetItem
  /// 사진 없을 때 제목 줄 오른쪽을 비우는 폭: 폴더 아이콘(32, `relativeTo: .body` 로 커진다) + 4. 아이콘과 같이 커진다.
  @ScaledMetric(relativeTo: .body) private var iconInset: CGFloat = 36
  @Environment(\.widgetRenderingMode) private var renderingMode
  @Environment(\.locale) private var locale

  var body: some View {
    ZStack(alignment: .bottomLeading) {
      if let photo = self.item.photo {
        WidgetPhotoImage(photo: photo)
        if self.renderingMode == .fullColor {
          LinearGradient(
            colors: [.black.opacity(0), .black.opacity(0.35), .black.opacity(0.65)],
            startPoint: .top,
            endPoint: .bottom
          )
        }
      } else {
        WidgetFolderIcon(folder: self.item.folder, size: 32)
          .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
          .padding(12)
      }
      VStack(alignment: .leading, spacing: 1) {
        // 사용자 입력 그대로 (문구 키로 쓰지 않는다)
        Text(verbatim: self.item.dDay.title)
          .font(.display(.subheadline))
          .lineLimit(1)
          .minimumScaleFactor(0.8)
          // 사진이 없으면 오른쪽 위 폴더 아이콘 자리를 비워 긴 제목이 아이콘에 닿지 않게 한다
          .padding(.trailing, self.item.photo == nil ? self.iconInset : 0)
        Text(WidgetText.count(self.item.status.label))
          .font(.display(.title2))
          .lineLimit(1)
          .minimumScaleFactor(0.5)
          .widgetAccentable()
        DDayWidgetDetailLines(item: self.item, font: .readable(.caption2))
      }
      .foregroundStyle(self.textStyle.style(self.renderingMode))
      .padding(12)
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(WidgetText.accessibilityLabel(self.item, locale: self.locale))
  }

  private var textStyle: WidgetTextStyle {
    if self.item.photo != nil {
      return .onPhoto
    }
    return self.item.folder == nil ? .onCard : .onFolderColor
  }
}

/// 중간 (자세히): 왼쪽 정사각 사진(없으면 폴더 색 칸 위 폴더 아이콘, 미분류는 아이콘만), 오른쪽 세로 줄
/// 제목 / 카운트 / 날짜(양력은 요일 포함, 음력은 음력 날짜) / 다음 기념일("다음 300일 · D-25", 없으면 줄 없음) /
/// 나이(나이 표시를 켠 디데이만). 줄마다 한 줄이고 자리가 모자라면 줄인다. 바탕은 기본 카드(`DDayWidgetView`). 상태 없음.
struct DDayMediumWidgetView: View {
  let item: DDayWidgetItem
  @Environment(\.widgetRenderingMode) private var renderingMode
  @Environment(\.locale) private var locale

  var body: some View {
    HStack(spacing: 0) {
      self.picture
        .aspectRatio(1, contentMode: .fit)
        .frame(maxHeight: .infinity)
      VStack(alignment: .leading, spacing: 3) {
        // 사용자 입력 그대로 (문구 키로 쓰지 않는다)
        Text(verbatim: self.item.dDay.title)
          .font(.display(.headline))
          .lineLimit(1)
          .minimumScaleFactor(0.8)
        Text(WidgetText.count(self.item.status.label))
          .font(.display(.title))
          .lineLimit(1)
          .minimumScaleFactor(0.6)
          .widgetAccentable()
        DDayWidgetDetailLines(item: self.item, font: .readable(.footnote))
      }
      .foregroundStyle(WidgetTextStyle.onCard.style(self.renderingMode))
      .padding(.horizontal, 16)
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(WidgetText.accessibilityLabel(self.item, locale: self.locale))
  }

  @ViewBuilder
  private var picture: some View {
    if let photo = self.item.photo {
      WidgetPhotoImage(photo: photo)
    } else {
      ZStack {
        if let folder = self.item.folder, self.renderingMode == .fullColor {
          folder.color.color
        }
        WidgetFolderIcon(folder: self.item.folder, size: 56)
      }
    }
  }
}

/// 작게·중간이 함께 쓰는 정보 줄: 날짜(양력은 요일 포함, 음력은 음력 날짜) / 다음 기념일("다음 300일 · D-25", 없으면 줄 없음) /
/// 나이(나이 표시를 켠 디데이만). 줄마다 한 줄이고 자리가 모자라면 줄인다. 글자 색은 부모가 정한다. 상태 없음.
struct DDayWidgetDetailLines: View {
  let item: DDayWidgetItem
  let font: Font
  @Environment(\.locale) private var locale

  var body: some View {
    Text(verbatim: WidgetText.dateText(self.item.status.date, locale: self.locale))
      .font(self.font)
      .lineLimit(1)
      .minimumScaleFactor(0.8)
    if let next = WidgetText.nextMilestoneText(
      self.item.nextMilestone,
      countingStyle: self.item.dDay.schedule.countingStyle,
      locale: self.locale
    ) {
      Text(verbatim: next)
        .font(self.font)
        .lineLimit(1)
        .minimumScaleFactor(0.8)
    }
    if let age = WidgetText.ageText(self.item.age, locale: self.locale) {
      Text(verbatim: age)
        .font(self.font)
        .lineLimit(1)
        .minimumScaleFactor(0.8)
    }
  }
}
