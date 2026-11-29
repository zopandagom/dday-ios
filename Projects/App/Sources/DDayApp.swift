import Core
import DDayEditorFeature
import DDayStoreImpl
import FolderManagerFeature
import Foundation
import HomeFeature
import LocalNotificationImpl
import PhotoImpl
import SwiftUI

/// 조립 지점. Client Impl 을 만들어 Feature Model 에 주입하는 곳은 여기뿐이다.
@main
struct DDayApp: App {
  @State private var flow: AppFlow
  @Environment(\.scenePhase) private var scenePhase

  init() {
    // 저장소는 앱에 하나. 여기서는 열지 않고 첫 호출에서 연다 (열기 실패는 목록의 불러오기 오류로 보인다).
    // 홈과 상세·편집 화면이 이 store 를 같이 쓴다.
    let store = DDayStoreClientImpl()
    // 사진 처리는 상태가 없어 앱에 하나만 둔다. 선택 버튼(PhotosPicker)은 편집 화면 슬롯에 주입한다
    // (App 은 PhotosUI 를 import 하지 않는다).
    let photoClient = PhotoClientImpl()
    // 로컬 알림 Client 는 만들 때(여기, `didFinishLaunching` 전) 알림 탭 delegate 를 붙이므로 앱에 하나만 둔다
    // (둘을 만들면 마지막 것이 delegate 를 가져간다). 설정 화면 열기도 이 Client 가 한다 (App 은 UIKit 을 import 하지 않는다).
    let notifications = LocalNotificationClientImpl()
    self._flow = State(initialValue: AppFlow(
      store: store,
      photoClient: photoClient,
      notifications: notifications,
      today: { CalendarDay(Date(), in: .autoupdatingCurrent) }
    ))
  }

  var body: some Scene {
    WindowGroup {
      NavigationStack {
        HomeView(model: self.flow.homeModel)
          // 상세는 한 단계 push 뿐이라 path 대신 item 바인딩. 뒤로 가기·스와이프의 set(nil) 을 흐름에 알린다.
          // 알림 탭으로 상세를 바꾸면 세션 id 가 바뀌므로 `.id` 로 새 View 를 만들어야 새 모델의 `onAppear`(압축본 읽기)가
          // 불린다 (id 없이 바꾸면 불리지 않는다, 시뮬레이터 실행 값).
          .navigationDestination(item: Binding(
            get: { self.flow.detail },
            set: { session in
              if session == nil {
                self.flow.detailDismissed()
              }
            }
          )) { session in
            DDayDetailView(model: session.model)
              .id(session.id)
          }
          // 폴더 관리 시트는 홈 위(NavigationStack 안쪽)에 띄우고, 폼은 시트 안 NavigationStack 에 push 한다.
          .sheet(item: Binding(
            get: { self.flow.folderManager },
            set: { session in
              if session == nil {
                self.flow.folderManagerDismissed()
              }
            }
          )) { session in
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
          }
      }
      .sheet(item: Binding(
        get: { self.flow.editor },
        set: { session in
          if session == nil {
            self.flow.editorSheetDismissed()
          }
        }
      )) { session in
        DDayEditorView(model: session.model, photoPickerButton: PhotoPickerButton.init)
      }
      // 알림 다시 예약: 앱 시작·앱 복귀 (권한 요청 없음). 홈의 복귀 처리(HomeView)와 별개다.
      .task {
        await self.flow.reminderModel.appLaunched()
      }
      // 알림 탭 구독 (끝나지 않는다, 위의 끝나는 회차와 따로 둔다). 콜드 스타트 탭은 이 구독보다 먼저 오고 Client 가 보관했다가 준다.
      .task {
        await self.flow.reminderModel.notificationOpensObserved()
      }
      .onChange(of: self.scenePhase) { _, phase in
        if phase == .active {
          Task { await self.flow.reminderModel.sceneBecameActive() }
        }
      }
    }
  }
}
