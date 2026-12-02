import Combine
import Core
import DesignSystem
import SwiftUI

/// 디데이 상세의 기념일 목록 화면 (상세 위 push). 상태는 상세와 같은 `DDayDetailModel` 을 읽는다.
/// 들어갈 때마다, 그리고 떠 있는 동안 스케줄이 바뀐 저장·체크 변경·저장 실패 되돌림·새로 저장으로 기념일 보기가 바뀔 때마다
/// (`timelineScrollGeneration`) 오늘 행으로 스크롤한다(`.center`:
/// 오늘 행을 화면 가운데로 옮겨 위로 지난 행, 아래로 다가올 행이 함께 보인다). 오늘 변경·제목·폴더·사진만 바뀐 저장으로는
/// 다시 스크롤하지 않는다. 아래쪽 행이 나타나면 Model 이 다음 묶음을 덧붙인다(애니메이션 없음).
/// 날짜를 구할 수 없게 되면(timeline nil) Model 이 이 화면을 닫고, 닫히는 동안은 빈 목록이다.
/// 목록 위 고정 영역(`safeAreaInset(.top)`)에 [100일 단위]·[연 단위] 체크 칩(`FolderChip.checkable`)을 두고, 누르면 Model 이
/// 같은 차례에 목록을 다시 만들고 오늘 행으로 다시 스크롤한다(세대 +1). 저장은 디데이마다이고, 실패하면 Model 이 저장된 값으로
/// 되돌리고(이때도 오늘로 다시 스크롤) 이 화면이 알림창을 띄운다(그동안 저장된 값으로 되돌려 눌렀으면 되돌림·다시 스크롤·
/// 알림창 없음). 칩은 좁거나 큰 글자면 세로로 쌓인다(말줄임 없음).
/// 목적지는 App·Example 이 상세 목적지 내용의 `.id` 바깥에 `navigationDestination(item:)` 로 붙이고 이 화면을 만든다.
public struct DDayTimelineView: View {
  let model: DDayDetailModel
  @Environment(\.scenePhase) private var scenePhase

  public init(model: DDayDetailModel) {
    self.model = model
  }

  public var body: some View {
    ScrollViewReader { proxy in
      List {
        if let timeline = self.model.timeline {
          Section {
            ForEach(timeline.rows) { row in
              DDayTimelineRowView(row: row, countingStyle: timeline.schedule.countingStyle)
                .onAppear {
                  self.model.timelineRowAppeared(row.day)
                }
            }
          }
          .appRowBackground()
        }
      }
      .listStyle(.insetGrouped)
      .safeAreaInset(edge: .top, spacing: 0) {
        if self.model.timeline != nil {
          self.filterBar
        }
      }
      .appScreenBackground()
      .navigationTitle(Text(HomeText.timelineTitle))
      .navigationBarTitleDisplayMode(.inline)
      // push 전환 중 첫 프레임부터 오늘 행에 있게 먼저 한 번 옮긴다. `.task` 만 쓰면 전환 중 1~2프레임(60fps) 맨 위 행이
      // 보였고, 이것을 더하니 0프레임이었다(iOS 27 시뮬레이터 녹화). 아래 `.task` 는 그대로 둬 자리를 다시 맞춘다.
      .onAppear {
        if let target = self.model.timelineScrollTarget {
          proxy.scrollTo(target, anchor: .center)
        }
      }
      // 새 View 의 첫 task(들어갈 때마다)와 세대가 바뀔 때(`DDayDetailModel.timelineScrollGeneration` 주석) 오늘 행으로 간다.
      .task(id: self.model.timelineScrollGeneration) {
        guard let target = self.model.timelineScrollTarget else { return }
        // `.task` 첫 차례에 바로 부르면 오늘 행이 처음 묶음 끝으로 튀는 경우가 있어(iOS 27 시뮬레이터에서 확인)
        // 한 차례 양보한 뒤 부른다.
        await Task.yield()
        proxy.scrollTo(target, anchor: .center)
      }
      // 위에 목록이 있으면 아래 상세 View 가 scenePhase 를 받지 않으므로 이 화면이 `sceneBecameActive()`(오늘 다시 구하기·
      // 실패한 압축본 다시 읽기)를 넘긴다. 함께 불려도 읽기는 하나다(I3). 날짜·시간대 변경 신호도 아래 상세가 받는다는 보장이
      // 없어 이 화면도 받는다. 같은 날이면 Model 이 아무것도 안 한다.
      .onChange(of: self.scenePhase) { _, phase in
        if phase == .active {
          self.model.sceneBecameActive()
        }
      }
      // 알림이 메인이 아닌 스레드에서 올 수 있어 메인으로 옮긴다.
      .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)
        .receive(on: DispatchQueue.main))
      { _ in
        self.model.calendarDayChanged()
      }
      .onReceive(
        NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange).receive(on: DispatchQueue.main)
      ) { _ in
        self.model.calendarDayChanged()
      }
      .alert(
        Text(HomeText.timelineFilterSaveFailedTitle),
        isPresented: Binding(
          get: { self.model.isTimelineFilterSaveFailedAlertPresented },
          set: { isPresented in
            if !isPresented {
              self.model.timelineFilterSaveFailedAlertDismissed()
            }
          }
        )
      ) {
        Button(HomeText.confirm) {}
      } message: {
        Text(HomeText.timelineFilterSaveFailedMessage)
      }
      .sensoryFeedback(trigger: self.model.timelineFilter) { old, new in
        HomeHaptics.timelineFilterChanged(
          from: old,
          to: new,
          isSaveFailedAlertPresented: self.model.isTimelineFilterSaveFailedAlertPresented
        )
      }
      .sensoryFeedback(trigger: self.model.isTimelineFilterSaveFailedAlertPresented) { _, isPresented in
        HomeHaptics.timelineFilterSaveFailedAlertChanged(isPresented: isPresented)
      }
    }
  }

  /// 목록 위 고정 체크 칩 영역. 배경이 화면 배경과 같아 행이 그 아래로 스크롤된다.
  private var filterBar: some View {
    ViewThatFits(in: .horizontal) {
      HStack(spacing: 8) { self.filterChips }
      VStack(alignment: .leading, spacing: 8) { self.filterChips }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(.horizontal, 16)
    .padding(.vertical, 8)
    .background(AppColor.background)
    .accessibilityElement(children: .contain)
    .accessibilityLabel(Text(HomeText.timelineFilterLabel))
  }

  /// [100일 단위] [연 단위] 순서. 켜짐은 칩이 `.isSelected` 로 읽힌다.
  @ViewBuilder
  private var filterChips: some View {
    FolderChip.checkable(
      title: Text(HomeText.timelineFilterHundredDays),
      isChecked: self.model.timelineFilter.showsHundredDays
    ) {
      self.model.timelineHundredDaysFilterToggled()
    }
    FolderChip.checkable(
      title: Text(HomeText.timelineFilterAnniversaries),
      isChecked: self.model.timelineFilter.showsAnniversaries
    ) {
      self.model.timelineAnniversariesFilterToggled()
    }
  }
}
