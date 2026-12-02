import Core
import DesignSystem
import SwiftUI

/// 디데이 카드 하나 (3:2): 배경(사진 썸네일, 사진이 없으면 폴더 색 기본 배경) 위에 제목·카운트(주아),
/// 날짜(고운돋움, 양력은 요일 포함, 음력이면 양력 줄 추가), 나이 표시를 켠 디데이의 나이 줄(고운돋움)과
/// D+·1일째의 지난 기간 줄(고운돋움).
public struct DDayCardView: View {
  let item: HomeItem
  @Environment(\.locale) private var locale

  public init(item: HomeItem) {
    self.item = item
  }

  public var body: some View {
    Color.clear
      .aspectRatio(PhotoCropGeometry.aspectRatio, contentMode: .fit)
      .background {
        self.background
          .accessibilityHidden(true)
      }
      .overlay(alignment: .bottom) {
        self.labels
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

  /// 글자 가독성을 위해 아래쪽을 어둡게 하고 흰 글자로 쓴다.
  private var labels: some View {
    HStack(alignment: .bottom, spacing: 12) {
      VStack(alignment: .leading, spacing: 4) {
        // 사용자 입력 그대로 (문구 키로 쓰지 않는다)
        Text(verbatim: self.item.dDay.title)
          .font(.display(.headline))
          .lineLimit(2)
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
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .opacity(0.85)
        }
      }
      Spacer(minLength: 8)
      VStack(alignment: .trailing, spacing: 2) {
        Text(HomeText.count(self.item.status.label))
          .font(.display(.title))
          // 큰 글자 설정에서도 카운트는 한 줄로 두고("D-" / "DAY" 로 끊기지 않게), 자리가 모자라면 줄인다.
          .lineLimit(1)
          .minimumScaleFactor(0.5)
        // D+·1일째면 지난 기간 줄
        if let elapsed = HomeText.elapsedText(self.item.status.elapsed, locale: self.locale) {
          Text(verbatim: elapsed)
            .font(.readable(.footnote))
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .opacity(0.85)
        }
      }
    }
    .foregroundStyle(.white)
    .padding(16)
    .frame(maxWidth: .infinity)
    .background {
      LinearGradient(colors: [.black.opacity(0), .black.opacity(0.55)], startPoint: .top, endPoint: .bottom)
    }
  }
}
