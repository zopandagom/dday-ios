import SwiftUI

/// 편집 화면의 나이 표시 섹션: 켜면 목록 카드·상세에 날짜를 생일로 본 나이를 보인다. 세는 방식 섹션 아래에 늘 보인다.
struct DDayEditorAgeSection: View {
  let model: DDayEditorModel

  var body: some View {
    Section {
      Toggle(isOn: Binding(
        get: { self.model.showsAge },
        set: { self.model.showsAgeChanged($0) }
      )) {
        Text(DDayEditorText.ageToggle)
      }
    } footer: {
      Text(DDayEditorText.ageFooter)
    }
  }
}
