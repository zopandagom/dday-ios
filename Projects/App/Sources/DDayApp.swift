import AppPreferencesImpl
import CalendarFeature
import Core
import DDayEditorFeature
import DDayStoreImpl
import DesignSystem
import FolderManagerFeature
import Foundation
import HomeFeature
import LocalNotificationImpl
import OnboardingFeature
import PhotoImpl
import SwiftUI
import WidgetKit

/// 조립 지점. Client Impl 을 만들어 Feature Model 에 주입하는 곳은 여기뿐이다.
/// 첫 실행이면 홈 위에 안내 덮개를 띄운다 (`AppFlow.onboarding`, Onboarding `onboardingOverlay`).
/// 화면 스택은 [홈]·[홈, 상세]·[홈, 상세, 목록]·[홈, 달력]·[홈, 달력, 상세]·[홈, 달력, 상세, 목록] 중 하나다
/// (`navigationDestination(item:)` 중첩. 목록은 기념일 목록 화면).
/// 디데이 공유 링크(유니버설 링크·앱 전용 주소)와 위젯 탭 주소(`zopandagom-dday://widget/…`)는 루트 `onOpenURL` 로 받아 흐름에
/// 넘기고, 거절·새 버전 알림창은 루트에 띄운다.
/// 저장소 쓰기가 성공할 때마다(저장소 Impl 의 `didChange`) 위젯 타임라인을 다시 만들게 한다(`WidgetCenter`).
/// 세 시트(폴더 관리·앱 정보·편집)의 `onDismiss` 는 보류한 공유 링크를 처리하게 흐름에 알린다 (`AppFlow+ShareLink.swift`).
/// DEBUG 빌드에는 App Store 스크린샷 촬영 모드가 있다(`Screenshots/`, `Tools/Screenshots/capture.sh`): 실행 인자
/// `-DDayScreenshot <장면>` 이 있으면 메모리 저장소·촬영 전용 설정·고정 오늘로 흐름을 만들고 샘플을 채워 그 장면을 연다.
/// 알림 회차(권한 읽기·예약)는 돌리지 않는다. Release 는 이 분기 없이 컴파일된다.
@main
struct DDayApp: App {
  @State private var flow: AppFlow
  @Environment(\.scenePhase) private var scenePhase
  #if DEBUG
    /// 촬영 모드의 장면 진행 (일반 실행이면 nil). `flow` 와 같이 `@State` 라 App init 이 다시 불려도 처음 만든 둘(같은 저장소)을 쓴다.
    @State private var screenshot: ScreenshotDriver?
  #endif

  init() {
    // 내비게이션 바 제목 글꼴(주아)과 글자색. 화면이 만들어지기 전에 한 번 둔다.
    // SwiftUI 툴바 글자 버튼에는 닿지 않아 각 버튼 라벨에 `.font(.display(.body))` 를 준다.
    AppAppearance.apply()
    // 사진 처리는 상태가 없어 앱에 하나만 둔다. 선택 버튼(PhotosPicker)은 편집 화면 슬롯에 주입한다
    // (App 은 PhotosUI 를 import 하지 않는다).
    let photoClient = PhotoClientImpl()
    // 로컬 알림 Client 는 만들 때(여기, `didFinishLaunching` 전) 알림 탭 delegate 를 붙이므로 앱에 하나만 둔다
    // (둘을 만들면 마지막 것이 delegate 를 가져간다). 설정 화면 열기도 이 Client 가 한다 (App 은 UIKit 을 import 하지 않는다).
    let notifications = LocalNotificationClientImpl()
    #if DEBUG
      // 촬영 모드: 디스크 저장소·`.standard` 설정 대신 촬영용 Client 와 고정 오늘을 쓴다 (`ScreenshotLaunch`).
      if let launch = ScreenshotLaunch(photoClient: photoClient) {
        self._flow = State(initialValue: AppFlow(
          store: launch.store,
          photoClient: photoClient,
          notifications: notifications,
          preferences: launch.preferences,
          today: launch.today
        ))
        self._screenshot = State(initialValue: launch.driver)
        return
      }
    #endif
    // 저장소는 앱에 하나. 여기서는 열지 않고 첫 호출에서 연다 (열기 실패는 목록의 불러오기 오류로 보인다).
    // 처음 열 때 옛 위치의 저장소를 App Group 컨테이너로 옮긴다 (위젯 확장이 같은 파일을 읽기 전용으로 연다).
    // 홈과 상세·편집 화면이 이 store 를 같이 쓴다.
    // 쓰기 save 가 성공할 때마다(이전·기본 폴더 생성 포함) 위젯 타임라인을 다시 만들게 한다. Impl 은 부르는 스레드를 정하지 않고
    // `WidgetCenter` 의 스레드 안전성을 확인하지 못해 메인 액터에서 부른다. 촬영 모드(위)는 메모리 저장소라 부르지 않는다.
    let store = DDayStoreClientImpl(didChange: {
      Task { @MainActor in WidgetCenter.shared.reloadAllTimelines() }
    })
    // 첫 실행 안내를 끝냈다는 표시(UserDefaults). 앱에 하나, 흐름이 init 에서 동기로 읽어 첫 화면을 정한다.
    let preferences = AppPreferencesClientImpl()
    self._flow = State(initialValue: AppFlow(
      store: store,
      photoClient: photoClient,
      notifications: notifications,
      preferences: preferences,
      today: { CalendarDay(Date(), in: .autoupdatingCurrent) }
    ))
  }

  var body: some Scene {
    WindowGroup {
      #if DEBUG
        if let screenshot = self.screenshot {
          ScreenshotHost(driver: screenshot, flow: self.flow) { self.root }
        } else {
          self.root
        }
      #else
        self.root
      #endif
    }
  }

  /// 앱 루트 화면 (홈 NavigationStack 과 시트·덮개·알림 회차).
  private var root: some View {
    NavigationStack {
      HomeView(model: self.flow.homeModel)
        // 내비게이션은 path 대신 item 바인딩 중첩(홈 → 달력, 달력 → 상세, 상세 → 기념일 목록 `detailDestination`)이다.
        // 뒤로 가기·스와이프의 set(nil) 을 흐름에 알린다. path 로 바꾸지 않는 이유: 이 구조로 push·닫기·바꾸기·프로그램 닫기가
        // 모두 맞게 동작했다 (시뮬레이터 실행 값. 기념일 목록 단계는 홈·달력 경로 반복과 알림 탭 바꾸기로 확인, PRODUCT "디데이 상세").
        // 상세 목적지는 두 곳이다: 달력이 없으면 홈의 목적지(아래), 있으면 달력 화면 안의 목적지가 그린다.
        // 홈의 목적지 하나로 달력 위 상세까지 그리면 달력이 스택에서 빠지고 뒤로 가면 홈으로 간다 (시뮬레이터 실행 값).
        // 알림 탭으로 상세를 바꾸면 세션 id 가 바뀌므로 `.id` 로 새 View 를 만들어야 새 모델의 `onAppear`(압축본 읽기)가
        // 불린다 (id 없이 바꾸면 불리지 않는다, 시뮬레이터 실행 값).
        // 기념일 목록 목적지는 상세 목적지 내용의 `.id` 바깥에 붙인다 (`detailDestination`): 바꾸기 때 목적지가 남아 false 로 바뀌게.
        .navigationDestination(item: Binding(
          get: { self.flow.calendar == nil ? self.flow.detail : nil },
          set: { session in
            if session == nil {
              self.flow.detailDismissed()
            }
          }
        )) { session in
          self.detailDestination(session)
        }
        // 달력 (홈의 [달력으로 보기]). 닫힘은 달력 위 상세도 지운다 (`calendarDismissed()`).
        .navigationDestination(item: Binding(
          get: { self.flow.calendar },
          set: { calendar in
            if calendar == nil {
              self.flow.calendarDismissed()
            }
          }
        )) { calendar in
          CalendarView(model: calendar.model)
            // 달력 위 상세 (항목 탭·달력이 떠 있을 때의 알림 탭).
            .navigationDestination(item: Binding(
              get: { self.flow.detail },
              set: { session in
                if session == nil {
                  self.flow.detailDismissed()
                }
              }
            )) { session in
              self.detailDestination(session)
            }
        }
        // 폴더 관리 시트는 홈 위(NavigationStack 안쪽)에 띄우고, 폼은 시트 안 NavigationStack 에 push 한다.
        .sheet(item: Binding(
          get: { self.flow.folderManager },
          set: { session in
            if session == nil {
              self.flow.folderManagerDismissed()
            }
          }
        ), onDismiss: { self.flow.sheetDidDismiss() }, content: { session in
          NavigationStack {
            FolderManagerView(model: session.model)
              .navigationDestination(item: Binding(
                get: { self.flow.folderForm },
                set: { form in
                  if form == nil {
                    self.flow.folderFormDismissed()
                  }
                }
              )) { form in
                FolderFormView(model: form.model)
              }
          }
          .appTheme()
        })
        // 앱 정보 시트 (앱 약속·개인정보 처리방침 링크·오픈소스 라이선스, AppInfoView). 닫힘([닫기]·끌어내림)은 바인딩 set(false) 로 흐름에 알린다.
        .sheet(isPresented: Binding(
          get: { self.flow.isInfoPresented },
          set: { isPresented in
            if !isPresented {
              self.flow.infoPresentationChanged(false)
            }
          }
        ), onDismiss: { self.flow.sheetDidDismiss() }, content: {
          AppInfoView()
            .appTheme()
        })
    }
    // 기본 글꼴(고운돋움)·글자색·강조색. 시트 내용에도 따로 붙인다.
    .appTheme()
    .sheet(item: Binding(
      get: { self.flow.editor },
      set: { session in
        if session == nil {
          self.flow.editorSheetDismissed()
        }
      }
    ), onDismiss: { self.flow.sheetDidDismiss() }, content: { session in
      DDayEditorView(model: session.model, photoPickerButton: PhotoPickerButton.init)
        .appTheme()
        // 받은 링크로 연 시트가 실제로 떴는지 흐름이 확인한다
        // (안 뜨면 3초 뒤 세션을 닫고 한 번 다시 연다, PRODUCT "디데이 공유 링크").
        .onAppear { self.flow.editorSheetAppeared(session.id) }
    })
    // 받은 공유 링크를 열 수 없음 (거절·새 버전). 닫힘([확인])은 바인딩 set(false) 로만 받는다.
    // 다른 표시 위에서 띄워도 SwiftUI 가 그것을 내리고 이 알림창을 띄운다 (iOS 27 시뮬레이터 실행 값).
    .alert(
      Text(self.flow.shareLinkAlert?.title ?? ShareLinkAlert.invalid.title),
      isPresented: Binding(
        get: { self.flow.shareLinkAlert != nil },
        set: { isPresented in
          if !isPresented {
            self.flow.shareLinkAlertDismissed()
          }
        }
      ),
      presenting: self.flow.shareLinkAlert
    ) { alert in
      Button(role: .cancel) {} label: {
        Text(alert.confirm)
      }
    } message: { alert in
      Text(alert.message)
    }
    // 첫 실행 안내 (홈 위 덮개). init 에서 만든 세션이라 첫 프레임부터 그린다. 아래 홈 불러오기·알림 회차는 그대로 돈다.
    // 편집 시트는 흐름이 안내 중 열지 않는다 (시트는 덮개 위에 뜰 수 있어 덮개에 기대지 않는다).
    .onboardingOverlay(self.flow.onboarding?.model)
    // 위젯 탭 (`zopandagom-dday://widget/dday/<id>`·`…/widget/calendar/<yyyy-MM-dd>`, Core `DDayWidgetLink`)이면 위젯 흐름으로,
    // 아니면 디데이 공유 링크 (유니버설 링크·`zopandagom-dday://share#…`)로 넘긴다. 둘 다 아닌 주소는 공유 링크 흐름이 무시한다.
    .onOpenURL { url in
      if let destination = DDayWidgetLink.read(url) {
        self.flow.widgetLinkOpened(destination)
      } else {
        self.flow.shareLinkOpened(url)
      }
    }
    // 알림 다시 예약: 앱 시작·앱 복귀 (권한 요청 없음). 홈의 복귀 처리(HomeView)와 별개다.
    .task {
      #if DEBUG
        // 촬영 모드는 알림 권한을 읽지도, 예약·비우기도 하지 않는다.
        guard self.screenshot == nil else { return }
      #endif
      await self.flow.reminderModel.appLaunched()
    }
    // 알림 탭 구독 (끝나지 않는다, 위의 끝나는 회차와 따로 둔다). 콜드 스타트 탭은 이 구독보다 먼저 오고 Client 가 보관했다가 준다.
    .task {
      await self.flow.reminderModel.notificationOpensObserved()
    }
    .onChange(of: self.scenePhase) { _, phase in
      #if DEBUG
        guard self.screenshot == nil else { return }
      #endif
      if phase == .active {
        Task { await self.flow.reminderModel.sceneBecameActive() }
      }
    }
  }

  /// 상세 목적지 내용 (홈의 목적지·달력 안 목적지가 같이 쓴다).
  /// 기념일 목록 목적지는 `.id` 바깥이라 알림 탭으로 세션이 바뀌어도 이 목적지는 남고 item 만 nil 이 되어 목록이 빠진다.
  /// 상세·목록 목적지가 같은 item 타입(`DetailSession`)을 쓴다. 이 조합에서 이상이 보이면 목록용으로 감싼 타입을 먼저 의심한다.
  private func detailDestination(_ session: AppFlow.DetailSession) -> some View {
    DDayDetailView(model: session.model)
      .id(session.id)
      .navigationDestination(item: Binding(
        get: { self.flow.presentedTimeline },
        set: { item in
          if item == nil {
            self.flow.timelineDismissed(detailSessionID: session.id)
          }
        }
      )) { timeline in
        DDayTimelineView(model: timeline.model)
      }
  }
}
