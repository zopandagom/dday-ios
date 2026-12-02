import Core
import DesignSystem
import SwiftUI

/// 디데이 카드 하나 (기본 3:2): 배경(사진 썸네일, 사진이 없으면 폴더 색 기본 배경) 위에 제목·카운트(주아),
/// 날짜(고운돋움, 양력은 요일 포함, 음력이면 양력 줄 추가), 나이 표시를 켠 디데이의 나이 줄(고운돋움)과
/// D+·1일째의 지난 기간 줄(고운돋움).
///
/// 큰 글자: 카드 높이는 3:2 와 글자 줄 높이 중 큰 값이라(`CardFrameLayout`) 글자가 카드 위로 잘리지 않는다
/// (카드가 길어지면 배경 사진은 높이에 맞춰 채워져 좌우가 더 잘린다. 저장된 사진은 그대로).
/// 손쉬운 사용 크기(AX1~AX5)에서는 카운트를 글자 줄 아래로 내려 글자 줄이 카드 너비를 다 쓰고, 제목·날짜·나이·지난 기간을
/// 말줄임·축소 없이 줄바꿈한다 (카운트만 한 줄로 두고 자리가 모자라면 줄인다).
public struct DDayCardView: View {
  let item: HomeItem
  @Environment(\.locale) private var locale
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  /// 글자 줄이 카드를 거의 다 덮음 (`CardFrameLayout.coversMostOfCard`). 배치에서 잰 값이라 View 일시 상태에 둔다.
  @State private var labelsCoverCard = false

  public init(item: HomeItem) {
    self.item = item
  }

  public var body: some View {
    CardFrameLayout(aspectRatio: PhotoCropGeometry.aspectRatio) {
      self.labels
        .onGeometryChange(for: Bool.self) { proxy in
          CardFrameLayout.coversMostOfCard(contentSize: proxy.size, aspectRatio: PhotoCropGeometry.aspectRatio)
        } action: { covers in
          self.labelsCoverCard = covers
        }
    }
    .background {
      ZStack {
        self.background
        // 쌓거나 글자 줄이 카드를 거의 다 덮으면 제목이 카드 위쪽에 오므로 카드 전체를 덮는 그라데이션을 깐다 (글자 줄 배경에 깔면
        // 쌓은 글자 줄이 3:2 안에 들어갈 때 카드 중간에서 어두운 띠가 끊긴다). 위도 어둡게 해 제목이 밝은 사진 위에서도 읽히게 한다.
        if self.usesCardScrim {
          LinearGradient(colors: [.black.opacity(0.35), .black.opacity(0.55)], startPoint: .top, endPoint: .bottom)
        }
      }
      .accessibilityHidden(true)
    }
    .clipShape(RoundedRectangle(cornerRadius: 16))
    .contentShape(RoundedRectangle(cornerRadius: 16))
    .padding(.vertical, 4)
    .accessibilityElement(children: .combine)
  }

  @ViewBuilder
  private var background: some View {
    if let photo = self.item.dDay.photo {
      CardThumbnailImage(photo: photo, folderColor: self.item.folder?.color)
    } else {
      DefaultCardBackground(folderColor: self.item.folder?.color)
    }
  }

  /// 손쉬운 사용 크기(AX1~AX5)면 글자 줄과 카운트를 세로로 쌓는다.
  private var isStacked: Bool {
    self.dynamicTypeSize.isAccessibilitySize
  }

  /// 카드 전체 그라데이션을 쓴다: 쌓거나(AX1~AX5), 나란히 둬도 글자 줄이 카드를 거의 다 덮을 때(xxxLarge 의 음력·나이 카드 등).
  private var usesCardScrim: Bool {
    self.isStacked || self.labelsCoverCard
  }

  /// 글자 가독성을 위해 아래쪽을 어둡게 하고 흰 글자로 쓴다.
  private var labels: some View {
    let layout = self.isStacked
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
      : AnyLayout(HStackLayout(alignment: .bottom, spacing: 12))
    return layout {
      self.textLines
      if !self.isStacked {
        Spacer(minLength: 8)
      }
      self.countLines
    }
    .foregroundStyle(.white)
    .padding(16)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background {
      // 그 밖에는 글자 줄 영역만 아래로 갈수록 어둡게 한다.
      if !self.usesCardScrim {
        LinearGradient(colors: [.black.opacity(0), .black.opacity(0.55)], startPoint: .top, endPoint: .bottom)
      }
    }
  }

  /// 제목, 날짜, 음력의 양력 줄, 나이 줄.
  private var textLines: some View {
    VStack(alignment: .leading, spacing: 4) {
      // 사용자 입력 그대로 (문구 키로 쓰지 않는다)
      Text(verbatim: self.item.dDay.title)
        .font(.display(.headline))
        .lineLimit(self.isStacked ? nil : 2)
      Text(verbatim: HomeText.cardDateText(self.item.status.date, locale: self.locale))
        .font(.readable(.subheadline))
        .opacity(0.85)
      // 음력이면 그 양력 날짜 줄
      if let solar = HomeText.cardSolarDate(self.item.status.date, locale: self.locale) {
        Text(verbatim: solar)
          .font(.readable(.footnote))
          .opacity(0.85)
      }
      // 나이 표시를 켠 디데이면 나이 줄
      if let age = HomeText.ageText(self.item.age, locale: self.locale) {
        Text(verbatim: age)
          .font(.readable(.footnote))
          .lineLimit(self.isStacked ? nil : 1)
          .minimumScaleFactor(self.isStacked ? 1 : 0.7)
          .opacity(0.85)
      }
    }
  }

  /// 카운트와 D+·1일째의 지난 기간 줄. 쌓을 때는 글자 줄과 같이 왼쪽에 붙인다.
  private var countLines: some View {
    VStack(alignment: self.isStacked ? .leading : .trailing, spacing: 2) {
      Text(HomeText.count(self.item.status.label))
        .font(.display(.title))
        // 큰 글자 설정에서도 카운트는 한 줄로 두고("D-" / "DAY" 로 끊기지 않게), 자리가 모자라면 줄인다.
        .lineLimit(1)
        .minimumScaleFactor(0.5)
      // D+·1일째면 지난 기간 줄
      if let elapsed = HomeText.elapsedText(self.item.status.elapsed, locale: self.locale) {
        Text(verbatim: elapsed)
          .font(.readable(.footnote))
          .lineLimit(self.isStacked ? nil : 1)
          .minimumScaleFactor(self.isStacked ? 1 : 0.7)
          .opacity(0.85)
      }
    }
  }
}
