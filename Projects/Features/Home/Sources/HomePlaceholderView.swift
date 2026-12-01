import DesignSystem
import SwiftUI

/// 홈 목록이 아닌 상태의 안내 (불러오는 중·불러오기 오류·빈 목록·필터 결과 없음). 목록이 있으면 아무것도 그리지 않는다.
/// `HomeView` 의 목록 안 안내 행으로 그린다. 제목·버튼은 주아, 설명은 고운돋움이다.
/// 빈 목록(디데이 0개)은 일러스트(`HomeAsset.emptyIllustration`), 불러오기 오류·필터 결과 없음은 아이콘
/// 에셋(`AppImage.loadError`·`AppImage.filterEmpty`)이다.
struct HomePlaceholderView: View {
  let model: HomeModel

  var body: some View {
    switch self.model.content {
    case .loading:
      ProgressView {
        Text(HomeText.loading)
          .font(.readable(.subheadline))
      }
    case .loadFailed:
      ContentUnavailableView {
        Label {
          Text(HomeText.loadFailedTitle)
            .font(.display(.title2))
        } icon: {
          AppImageIcon(.loadError, size: 64, relativeTo: .largeTitle)
        }
      } description: {
        Text(HomeText.loadFailedMessage)
          .font(.readable(.body))
      } actions: {
        Button {
          Task { await self.model.retryButtonTapped() }
        } label: {
          Text(HomeText.retry)
            .font(.display(.body))
        }
        .appProminentButton()
      }
    case let .loaded(items) where items.isEmpty && self.model.hasDDays:
      // 디데이는 있는데 지금 필터에 맞는 것이 없다. 툴바 [+] 가 있어 버튼은 두지 않는다.
      // 미분류는 폴더가 아니므로 제목·설명을 따로 둔다.
      ContentUnavailableView {
        Label {
          Group {
            if self.model.filter == .unfiled {
              Text(HomeText.filterEmptyUnfiledTitle)
            } else {
              Text(HomeText.filterEmptyFolderTitle)
            }
          }
          .font(.display(.title2))
        } icon: {
          AppImageIcon(.filterEmpty, size: 64, relativeTo: .largeTitle)
        }
      } description: {
        Group {
          if self.model.filter == .unfiled {
            Text(HomeText.filterEmptyUnfiledMessage)
          } else {
            Text(HomeText.filterEmptyFolderMessage)
          }
        }
        .font(.readable(.body))
      }
    case let .loaded(items) where items.isEmpty:
      ContentUnavailableView {
        Label {
          Text(HomeText.emptyTitle)
            .font(.display(.title2))
        } icon: {
          Image(HomeAsset.emptyIllustration, bundle: .module)
            .resizable()
            .scaledToFit()
            .frame(width: 160, height: 160)
            .accessibilityHidden(true)
        }
      } description: {
        Text(HomeText.emptyMessage)
          .font(.readable(.body))
      } actions: {
        Button {
          self.model.addButtonTapped()
        } label: {
          Text(HomeText.add)
            .font(.display(.body))
        }
        .appProminentButton()
      }
    case .loaded:
      EmptyView()
    }
  }
}
