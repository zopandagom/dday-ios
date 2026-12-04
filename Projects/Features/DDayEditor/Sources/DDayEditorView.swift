import Core
import DDayStoreInterface
import DesignSystem
import PhotoInterface
import SwiftUI

/// 디데이 추가·수정 화면 (시트 내용 전체, 자기 NavigationStack 포함). 배경·행은 팔레트(`appScreenBackground`·`appRowBackground`),
/// 글꼴은 화면 루트(App·Example)의 `appTheme()` 기본 글꼴(고운돋움)이다.
/// 상태를 읽어 그리기만 하고, 사용자 동작은 Model 의 이벤트 메서드로 넘긴다.
/// 사진 선택 버튼은 App(실제 PhotosPicker)·Example(Fake)이 `photoPickerButton` 으로 주입한다 (Feature 는 PhotosUI 를 쓰지 않는다).
/// 자르기 화면은 시트 안 내비게이션 push 다 (선택기 시트가 내려가는 중에도 모달 표시가 겹치지 않게).
/// 저장·삭제 성공과 실패 알림창에 햅틱을 준다 (`DDayEditorHaptics`).
public struct DDayEditorView<PickerButton: View>: View {
  let model: DDayEditorModel
  let photoPickerButton: @MainActor (PhotoPickerButtonConfiguration) -> PickerButton

  public init(
    model: DDayEditorModel,
    photoPickerButton: @escaping @MainActor (PhotoPickerButtonConfiguration) -> PickerButton
  ) {
    self.model = model
    self.photoPickerButton = photoPickerButton
  }

  public var body: some View {
    NavigationStack {
      Form {
        Group {
          // 받은 공유 링크로 열었으면 맨 위에 안내 한 줄 (폴더는 미분류로 시작한다).
          if self.model.isFromShareLink {
            Section {
              Text(DDayEditorText.shareLinkNotice)
            }
          }
          DDayEditorPhotoSection(model: self.model, photoPickerButton: self.photoPickerButton)
          self.titleSection
          // 폴더 목록이 없으면(홈 불러오기 전·실패) 섹션을 숨긴다. 추가는 미분류로, 수정은 원래 폴더 id 로 저장한다
          // (`EditorFolderSelection.savedFolderID`).
          if !self.model.folders.isEmpty {
            self.folderSection
          }
          DDayEditorDateSection(model: self.model)
          self.repeatSection
          self.countingSection
          DDayEditorAgeSection(model: self.model)
          DDayEditorReminderSection(model: self.model)
          if self.model.isEditingExisting {
            self.deleteSection
          }
        }
        .appRowBackground()
      }
      .appScreenBackground()
      .disabled(self.model.isBusy)
      .navigationTitle(Text(self.model.isAddMode ? DDayEditorText.addTitle : DDayEditorText.editTitle))
      .navigationBarTitleDisplayMode(.inline)
      .toolbar { self.toolbar }
      .navigationDestination(isPresented: Binding(
        get: { self.model.isCropPresented },
        set: { isPresented in
          // 버리기 확인창 때문에 잠시 내린 것이면 작업 이미지를 버리지 않는다 (Model 도 무시한다).
          if !isPresented, !self.model.isDiscardConfirmationPresented {
            self.model.cropCancelled()
          }
        }
      )) {
        DDayEditorCropView(model: self.model)
      }
      .confirmationDialog(
        Text(DDayEditorText.discardTitle),
        isPresented: Binding(
          get: { self.model.isDiscardConfirmationPresented },
          set: { isPresented in
            if !isPresented {
              self.model.discardConfirmationDismissed()
            }
          }
        ),
        titleVisibility: .visible
      ) {
        Button(role: .destructive) {
          self.model.discardConfirmed()
        } label: {
          Text(DDayEditorText.discardAction)
        }
        // 닫힘은 바인딩 set(false) 로만 받는다.
        Button(role: .cancel) {} label: {
          Text(DDayEditorText.keepEditing)
        }
      }
      .alert(
        Text(DDayEditorText.alertTitle(self.model.alert)),
        isPresented: Binding(
          get: { self.model.isAlertPresented },
          set: { isPresented in
            if !isPresented {
              self.model.alertDismissed()
            }
          }
        ),
        presenting: self.model.alert
      ) { kind in
        switch kind {
        case .notFoundOnSave:
          // 같은 차례에 저장을 시작하도록 Task 로 감싸지 않고 바로 부른다.
          Button {
            self.model.saveAsNewTapped()
          } label: {
            Text(DDayEditorText.saveAsNew)
          }
          Button(role: .cancel) {} label: {
            Text(DDayEditorText.cancel)
          }
        case .saveFailed, .deleteFailed:
          Button(role: .cancel) {} label: {
            Text(DDayEditorText.confirm)
          }
        }
      } message: { kind in
        Text(DDayEditorText.alertMessage(kind, isStoredPhotoLost: self.model.isPhotoLostMessageShown))
      }
    }
    .interactiveDismissDisabled(self.model.isDismissDisabled)
    .sensoryFeedback(trigger: self.model.phase) { old, new in
      DDayEditorHaptics.phaseChanged(from: old, to: new)
    }
    .sensoryFeedback(trigger: self.model.isAlertPresented) { _, isPresented in
      DDayEditorHaptics.alertChanged(isPresented: isPresented, alert: self.model.alert)
    }
  }

  // MARK: - 툴바

  @ToolbarContentBuilder
  private var toolbar: some ToolbarContent {
    ToolbarItem(placement: .cancellationAction) {
      Button {
        self.model.cancelButtonTapped()
      } label: {
        Text(DDayEditorText.cancel)
          .font(.display(.body))
      }
      .disabled(self.model.isBusy)
    }
    ToolbarItem(placement: .confirmationAction) {
      if self.model.phase == .saving {
        ProgressView()
      } else {
        // 같은 차례에 저장 중이 되도록 Task 로 감싸지 않고 바로 부른다.
        Button {
          self.model.saveButtonTapped()
        } label: {
          Text(DDayEditorText.save)
            .font(.display(.body))
        }
        .disabled(!self.model.canSave)
      }
    }
  }

  // MARK: - 제목

  private var titleSection: some View {
    Section {
      TextField(text: Binding(get: { self.model.title }, set: { self.model.titleChanged($0) })) {
        Text(DDayEditorText.fieldTitle)
      }
    } footer: {
      if self.model.isTitleEmpty {
        Text(DDayEditorText.titleEmpty)
      }
    }
  }

  // MARK: - 폴더

  /// 메뉴 Picker (시트 안 자르기 push 와 내비게이션 방식이 섞이지 않게 `.navigationLink` 스타일은 쓰지 않는다).
  /// 메뉴는 라벨의 Image·Text 만 쓰므로 아이콘 크기를 미리 정한 `FolderMenuLabel` 을 쓴다.
  private var folderSection: some View {
    Section {
      Picker(selection: Binding(get: { self.model.folderID }, set: { self.model.folderChanged($0) })) {
        FolderMenuLabel.unfiled.tag(UUID?.none)
        ForEach(self.model.folders) { folder in
          FolderMenuLabel(name: folder.name, icon: folder.icon).tag(Optional(folder.id))
        }
      } label: {
        Text(DDayEditorText.folderSection)
      }
    }
  }

  // MARK: - 반복·세는 방식

  private var repeatSection: some View {
    Section {
      Picker(selection: Binding(get: { self.model.repeatRule }, set: { self.model.repeatRuleChanged($0) })) {
        ForEach(RepeatRule.allCases, id: \.self) { rule in
          Text(DDayEditorText.repeatRule(rule)).tag(rule)
        }
      } label: {
        Text(DDayEditorText.repeatSection)
      }
    }
  }

  private var countingSection: some View {
    Section {
      Picker(selection: Binding(
        get: { self.model.countingStyle },
        set: { self.model.countingStyleChanged($0) }
      )) {
        ForEach(CountingStyle.allCases, id: \.self) { style in
          Text(DDayEditorText.counting(style)).tag(style)
        }
      } label: {
        Text(DDayEditorText.countingSection)
      }
      // D-day 방식일 때만 (다른 방식으로 바꾸면 숨고 값은 모델이 남긴다).
      if self.model.showsIncludesStartDayToggle {
        Toggle(isOn: Binding(
          get: { self.model.includesStartDay },
          set: { self.model.includesStartDayChanged($0) }
        )) {
          Text(DDayEditorText.includesStartDayToggle)
        }
      }
    } footer: {
      if self.model.showsIncludesStartDayToggle {
        Text(DDayEditorText.includesStartDayFooter(self.model.repeatRule))
      }
    }
  }

  // MARK: - 삭제

  private var deleteSection: some View {
    Section {
      Button(role: .destructive) {
        self.model.deleteButtonTapped()
      } label: {
        Text(DDayEditorText.delete)
      }
      // 사진 처리 중에는 삭제하지 않는다 (Model 도 무시한다).
      .disabled(self.model.isPhotoBusy)
      .confirmationDialog(
        Text(DDayEditorText.deleteConfirmTitle),
        isPresented: Binding(
          get: { self.model.isDeleteConfirmationPresented },
          set: { isPresented in
            if !isPresented {
              self.model.deleteConfirmationDismissed()
            }
          }
        ),
        titleVisibility: .visible
      ) {
        // 같은 차례에 삭제 중이 되도록 Task 로 감싸지 않고 바로 부른다.
        Button(role: .destructive) {
          self.model.deleteConfirmed()
        } label: {
          Text(DDayEditorText.deleteConfirmAction)
        }
        Button(role: .cancel) {} label: {
          Text(DDayEditorText.cancel)
        }
      }
    }
  }
}
