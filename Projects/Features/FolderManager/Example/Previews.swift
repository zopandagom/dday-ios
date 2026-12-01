import Core
import DDayStoreInterface
import DDayStoreTesting
import DesignSystem
import FolderManagerFeature
import SwiftUI

@MainActor
private func previewManager(_ scenario: ExampleScenario) -> FolderManagerModel {
  let setup = scenario.makeSetup()
  return FolderManagerModel(
    folders: setup.folders,
    dDayCounts: setup.dDayCounts,
    store: setup.store,
    onAddTapped: {},
    onEditTapped: { _ in },
    onFoldersChanged: { _ in },
    onDDayDeleted: { _ in }
  )
}

@MainActor
private func previewForm(_ mode: FolderFormMode, name: String? = nil) -> FolderFormModel {
  let model = FolderFormModel(
    mode: mode,
    store: DDayStoreClientFake(folders: ExampleFolders.defaults),
    onFinished: { _ in }
  )
  if let name {
    model.nameChanged(name)
  }
  return model
}

#Preview("관리 (기본 폴더만)") {
  NavigationStack {
    FolderManagerView(model: previewManager(.defaultOnly))
  }
}

#Preview("관리 (직접 만든 폴더 여럿)") {
  NavigationStack {
    FolderManagerView(model: previewManager(.customFolders))
  }
}

#Preview("관리 (폴더 없음)") {
  NavigationStack {
    FolderManagerView(model: previewManager(.noFolders))
  }
}

#Preview("폼 추가") {
  NavigationStack {
    FolderFormView(model: previewForm(.add))
  }
}

#Preview("폼 수정 (기본 폴더)") {
  NavigationStack {
    FolderFormView(model: previewForm(.edit(ExampleFolders.defaults[0])))
  }
}

#Preview("폼 수정 (21자 이름)") {
  NavigationStack {
    FolderFormView(model: previewForm(.edit(ExampleFolders.custom[0]), name: String(repeating: "가", count: 21)))
  }
}

// MARK: - 라이트·다크 (App 과 같은 `appTheme()`)

#Preview("테마: 관리 라이트") {
  NavigationStack {
    FolderManagerView(model: previewManager(.customFolders))
  }
  .appTheme()
  .preferredColorScheme(.light)
}

#Preview("테마: 관리 다크") {
  NavigationStack {
    FolderManagerView(model: previewManager(.customFolders))
  }
  .appTheme()
  .preferredColorScheme(.dark)
}

#Preview("테마: 폼 수정 다크") {
  NavigationStack {
    FolderFormView(model: previewForm(.edit(ExampleFolders.defaults[0])))
  }
  .appTheme()
  .preferredColorScheme(.dark)
}

// MARK: - 동작 줄이기 (`AppMotion`: 고른 색·아이콘 칸이 커지지 않는다)

#Preview("움직임: 폼 추가 동작 줄이기 라이트") {
  NavigationStack {
    FolderFormView(model: previewForm(.add))
  }
  .appTheme()
  .preferredColorScheme(.light)
  .appReduceMotion(true)
}

#Preview("움직임: 폼 추가 동작 줄이기 다크") {
  NavigationStack {
    FolderFormView(model: previewForm(.add))
  }
  .appTheme()
  .preferredColorScheme(.dark)
  .appReduceMotion(true)
}

// MARK: - 큰 글자 (AX5: 폴더 행·화살표·[새 폴더]·아이콘 칸이 글자 크기를 따라 커지는지)

#Preview("큰 글자: 관리") {
  NavigationStack {
    FolderManagerView(model: previewManager(.customFolders))
  }
  .appTheme()
  .dynamicTypeSize(.accessibility5)
}

#Preview("큰 글자: 폼 수정") {
  NavigationStack {
    FolderFormView(model: previewForm(.edit(ExampleFolders.defaults[0])))
  }
  .appTheme()
  .dynamicTypeSize(.accessibility5)
}

// MARK: - 펠트 도형 (색 원·아이콘 칸 배지, 다크 큰 글자에서 격자 열 수가 줄어드는지)

#Preview("다크 큰 글자: 폼 (펠트 원·배지)") {
  NavigationStack {
    FolderFormView(model: previewForm(.edit(ExampleFolders.defaults[0])))
  }
  .appTheme()
  .preferredColorScheme(.dark)
  .dynamicTypeSize(.xxxLarge)
}
