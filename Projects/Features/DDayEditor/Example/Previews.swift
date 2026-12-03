import DDayEditorFeature
import DesignSystem
import PhotoTesting
import SwiftUI

#Preview("추가") {
  @Previewable @State var model = ExampleScenario.addEmptyTitle.makePreviewModel()
  DDayEditorView(model: model, photoPickerButton: PhotoPickerButtonFake.init)
}

#Preview("추가 (가족 칩에서 열림)") {
  @Previewable @State var model = ExampleScenario.addInFolder.makePreviewModel()
  DDayEditorView(model: model, photoPickerButton: PhotoPickerButtonFake.init)
}

#Preview("수정 (연인 폴더)") {
  @Previewable @State var model = ExampleScenario.editWithFolder.makePreviewModel()
  DDayEditorView(model: model, photoPickerButton: PhotoPickerButtonFake.init)
}

#Preview("폴더 없음 (섹션 숨김)") {
  @Previewable @State var model = ExampleScenario.noFolders.makePreviewModel()
  DDayEditorView(model: model, photoPickerButton: PhotoPickerButtonFake.init)
}

#Preview("링크로 받은 디데이 (음력 윤달·매년)") {
  @Previewable @State var model = ExampleScenario.sharedLink.makePreviewModel()
  DDayEditorView(model: model, photoPickerButton: PhotoPickerButtonFake.init)
}

#Preview("수정(사진 있음)") {
  @Previewable @State var model = ExampleScenario.editWithPhoto.makePreviewModel()
  DDayEditorView(model: model, photoPickerButton: PhotoPickerButtonFake.init)
}

#Preview("수정(음력 윤달)") {
  @Previewable @State var model = ExampleScenario.editLunarLeap.makePreviewModel()
  DDayEditorView(model: model, photoPickerButton: PhotoPickerButtonFake.init)
}

#Preview("D+ 연·100일 단위 알림") {
  @Previewable @State var model = ExampleScenario.dPlusReminder.makePreviewModel()
  DDayEditorView(model: model, photoPickerButton: PhotoPickerButtonFake.init)
}

#Preview("지난 디데이 (디데이 알림 숨김)") {
  @Previewable @State var model = ExampleScenario.pastDDay.makePreviewModel()
  DDayEditorView(model: model, photoPickerButton: PhotoPickerButtonFake.init)
}

#Preview("알림 거부 안내") {
  @Previewable @State var model = ExampleScenario.notificationDenied.makePreviewModel()
  DDayEditorView(model: model, photoPickerButton: PhotoPickerButtonFake.init)
}

#Preview("지원 안 되는 날짜") {
  @Previewable @State var model = ExampleScenario.unsupportedDate.makePreviewModel()
  DDayEditorView(model: model, photoPickerButton: PhotoPickerButtonFake.init)
}

// MARK: - 라이트·다크 (App 과 같은 `appTheme()`)

#Preview("테마: 수정 라이트") {
  @Previewable @State var model = ExampleScenario.editWithFolder.makePreviewModel()
  DDayEditorView(model: model, photoPickerButton: PhotoPickerButtonFake.init)
    .appTheme()
    .preferredColorScheme(.light)
}

#Preview("테마: 수정 다크") {
  @Previewable @State var model = ExampleScenario.editWithFolder.makePreviewModel()
  DDayEditorView(model: model, photoPickerButton: PhotoPickerButtonFake.init)
    .appTheme()
    .preferredColorScheme(.dark)
}

#Preview("테마: 알림 거부 안내 다크") {
  @Previewable @State var model = ExampleScenario.notificationDenied.makePreviewModel()
  DDayEditorView(model: model, photoPickerButton: PhotoPickerButtonFake.init)
    .appTheme()
    .preferredColorScheme(.dark)
}

// MARK: - 동작 줄이기 (`AppMotion`)

#Preview("움직임: 수정 동작 줄이기 다크") {
  @Previewable @State var model = ExampleScenario.editWithFolder.makePreviewModel()
  DDayEditorView(model: model, photoPickerButton: PhotoPickerButtonFake.init)
    .appTheme()
    .preferredColorScheme(.dark)
    .appReduceMotion(true)
}

// MARK: - 큰 글자 (AX5: 사진 자리·[사진 추가]·폴더 메뉴 아이콘이 글자 크기를 따라 커지는지)

#Preview("큰 글자: 수정 (사진 있음)") {
  @Previewable @State var model = ExampleScenario.editWithPhoto.makePreviewModel()
  DDayEditorView(model: model, photoPickerButton: PhotoPickerButtonFake.init)
    .appTheme()
    .dynamicTypeSize(.accessibility5)
}

#Preview("큰 글자: 추가 (사진 없음)") {
  @Previewable @State var model = ExampleScenario.addEmptyTitle.makePreviewModel()
  DDayEditorView(model: model, photoPickerButton: PhotoPickerButtonFake.init)
    .appTheme()
    .dynamicTypeSize(.accessibility5)
}
