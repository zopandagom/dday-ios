import Combine
import Core
import DesignSystem
import SwiftUI

/// 디데이 상세. 상태를 읽어 그리기만 하고, 사용자 동작·앱 상태 변화는 Model 의 이벤트 메서드로 넘긴다.
/// 제목·카운트는 주아, 정보 행은 기본 글꼴(고운돋움)이고 배경은 팔레트(`appScreenBackground`·`appRowBackground`)다.
/// 툴바 [공유] 는 모델 상태로 iOS 공유 시트(`ShareSheet`)를 띄운다 (`DDayDetailModel+Share.swift`).
/// 정보 행 맨 아래 [기념일] 행(다음 기념일 요약)을 누르면 `timelineRowTapped()` 로 기념일 목록 화면(`DDayTimelineView`)을
/// 띄운다. 날짜를 구할 수 없으면 [기념일] 행을 숨긴다.
/// 상세의 NavigationStack, 이 화면으로의 목적지, 목록 화면으로의 목적지는 모두 App·Example 이 붙인다. 목록 목적지는 상세 목적지
/// 내용의 `.id(세션 id)` 바깥에 둔다: 알림 탭으로 상세가 다른 디데이로 바뀌면 이 View 는 버려지지만 목적지는 남아
/// item 이 nil 이 되어(새 모델은 `isTimelinePresented == false`) 옛 목록이 빠진다. 이 View 안에 두면 버려진 목적지가 띄운
/// 목록이 남았다(iOS 27 시뮬레이터에서 확인).
public struct DDayDetailView: View {
  let model: DDayDetailModel
  @Environment(\.scenePhase) private var scenePhase
  @Environment(\.locale) private var locale
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize

  public init(model: DDayDetailModel) {
    self.model = model
  }

  public var body: some View {
    List {
      Section {
        self.header
          .listRowInsets(EdgeInsets())
          .listRowBackground(Color.clear)
      }
      Section {
        self.rows
      }
      .appRowBackground()
    }
    .listStyle(.insetGrouped)
    .appScreenBackground()
    // 사용자 입력 그대로 (문구 키로 쓰지 않는다)
    .navigationTitle(Text(verbatim: self.model.dDay.title))
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      // [공유] → [편집] 순서. 지워진 뒤 닫히지 않았을 때를 대비해 숨긴다 (뒤로 가기로는 돌아갈 수 있다).
      // [공유] 는 앱이 스스로 거절할 링크(제목이 비었거나 지원 범위 밖 날짜)면 숨긴다.
      ToolbarItemGroup(placement: .primaryAction) {
        if !self.model.isRemoved {
          if self.model.shareURL != nil {
            Button {
              self.model.shareButtonTapped()
            } label: {
              AppImage.share.renderedImage(side: AppImage.toolbarSide)
            }
            .accessibilityLabel(Text(HomeText.detailShare))
          }
          Button {
            self.model.editButtonTapped()
          } label: {
            Text(HomeText.detailEdit)
              .font(.display(.body))
          }
        }
      }
    }
    // 공유 시트는 모델 상태로 띄운다 (`DDayDetailModel+Share.swift`). 닫힘(끌어내림)은 상태만 끄고, 다 내려간 뒤
    // `onDismiss` 가 App 에 알린다.
    .sheet(
      isPresented: Binding(
        get: { self.model.isSharePresented },
        set: { presented in
          if !presented {
            self.model.shareSheetDismissed()
          }
        }
      ),
      onDismiss: {
        self.model.shareSheetDidDisappear()
      },
      content: {
        if let url = self.model.shareURL, let title = self.model.shareTitle {
          ShareSheet(url: url, title: title) {
            self.model.shareSheetDismissed()
          }
          .presentationDetents([.medium, .large])
        }
      }
    )
    .onAppear {
      self.model.onAppear()
    }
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
  }

  /// 사진, 제목(나이 표시를 켰으면 아래에 나이 줄), 카운트. 큰 글자(AX1~AX5)면 카운트를 아래로 쌓는다.
  private var header: some View {
    VStack(alignment: .leading, spacing: 12) {
      DetailPhotoView(
        photo: self.model.dDay.photo,
        largePhoto: self.model.largePhoto,
        folderColor: self.model.folder?.color
      )
      self.titleLayout {
        VStack(alignment: .leading, spacing: 4) {
          // 사용자 입력 그대로 (문구 키로 쓰지 않는다)
          Text(verbatim: self.model.dDay.title)
            .font(.display(.title2))
          // 나이 표시를 켠 디데이면 카드와 같은 나이 줄
          if let age = HomeText.ageText(self.model.age, locale: self.locale) {
            Text(verbatim: age)
              .font(.readable(.subheadline))
              .foregroundStyle(.secondary)
          }
        }
        if !self.isStacked {
          Spacer(minLength: 8)
        }
        Text(HomeText.count(self.model.status.label))
          .font(.display(.largeTitle))
          // 큰 글자 설정에서도 카운트는 한 줄로 두고, 자리가 모자라면 줄인다 (카드와 같다).
          .lineLimit(1)
          .minimumScaleFactor(0.5)
      }
      .padding(.horizontal, 4)
    }
    .padding(.vertical, 8)
  }

  /// 손쉬운 사용 크기(AX1~AX5)면 카드와 같이 카운트를 제목·나이 아래로 내려 제목·나이 줄이 너비를 다 쓰게 한다.
  private var isStacked: Bool {
    self.dynamicTypeSize.isAccessibilitySize
  }

  private var titleLayout: AnyLayout {
    self.isStacked
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
      : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
  }

  @ViewBuilder
  private var rows: some View {
    let schedule = self.model.dDay.schedule
    LabeledContent {
      if let folder = self.model.folder {
        FolderLabel(name: folder.name, color: folder.color, icon: folder.icon)
      } else {
        FolderLabel.unfiled
      }
    } label: {
      Text(HomeText.detailFolder)
    }
    LabeledContent {
      VStack(alignment: .trailing, spacing: 2) {
        Text(verbatim: HomeText.dateText(self.model.status.date, locale: self.locale))
        if let solar = self.solarDay {
          Text(verbatim: HomeText.detailSolarDate(solar, locale: self.locale))
            .font(.readable(.footnote))
        }
      }
    } label: {
      Text(HomeText.detailDate)
    }
    if schedule.repeatRule == .yearly, schedule.countingStyle == .dDay {
      LabeledContent {
        Text(verbatim: HomeText.dateText(schedule.date, locale: self.locale))
      } label: {
        Text(HomeText.detailFirstDate)
      }
    }
    // 반복은 D-day 방식에서만 쓴다.
    if schedule.countingStyle == .dDay {
      LabeledContent {
        Text(HomeText.repeatText(schedule.repeatRule))
      } label: {
        Text(HomeText.detailRepeat)
      }
    }
    LabeledContent {
      Text(HomeText.countingText(schedule.countingStyle, includesStartDay: schedule.includesStartDay))
    } label: {
      Text(HomeText.detailCounting)
    }
    if let timeline = self.model.timeline {
      self.timelineRow(timeline)
    }
  }

  /// [기념일] 행: 왼쪽 라벨, 오른쪽 다음 기념일 요약(없으면 생략)과 화살표 (폴더 관리 행과 같은 모양).
  /// 요약은 목록의 체크를 따른다(필터를 적용한 `timeline.highlight`): 둘 다 끄고 디데이 날짜가 지났으면 화살표만.
  /// 큰 글자(AX1~AX5)면 헤더처럼 요약·화살표를 라벨 아래로 쌓는다(줄바꿈만, 말줄임·축소 없음).
  /// VoiceOver 는 라벨 안을 한 요소("기념일" + 값 "다음 300일, 25일 남음")로 묶고, 버튼 특성은 Button 이 준다.
  private func timelineRow(_ timeline: DDayTimeline) -> some View {
    let countingStyle = timeline.schedule.countingStyle
    let summary = HomeText.timelineSummary(timeline.highlight, countingStyle: countingStyle, locale: self.locale)
    let spoken = HomeText.timelineSummaryAccessibilityValue(
      timeline.highlight,
      countingStyle: countingStyle,
      locale: self.locale
    )
    return Button {
      self.model.timelineRowTapped()
    } label: {
      self.timelineRowLayout {
        Text(HomeText.timelineTitle)
          .foregroundStyle(AppColor.text)
        if !self.isStacked {
          Spacer(minLength: 8)
        }
        HStack(spacing: 8) {
          if let summary {
            Text(verbatim: summary)
              .foregroundStyle(.secondary)
              .fixedSize(horizontal: false, vertical: true)
          }
          AppImageIcon(.chevron, size: 14, relativeTo: .footnote)
        }
      }
      .contentShape(Rectangle())
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(Text(HomeText.timelineTitle))
      .accessibilityValue(Text(verbatim: spoken ?? ""))
    }
    .buttonStyle(.plain)
  }

  private var timelineRowLayout: AnyLayout {
    self.isStacked
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
      : AnyLayout(HStackLayout(alignment: .center, spacing: 12))
  }

  /// 카운트가 가리키는 날짜가 음력이면 그 양력 날짜. 양력이거나 계산할 수 없으면 nil.
  private var solarDay: CalendarDay? {
    guard case let .lunar(lunar) = self.model.status.date else { return nil }
    return KoreanLunarCalendar.solarDay(from: lunar)
  }
}
