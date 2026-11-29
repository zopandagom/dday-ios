import DesignSystem
import SwiftUI

/// 앱 정보 시트 내용 (자기 NavigationStack 포함): 앱 약속과 오픈소스(글꼴) 라이선스. 저장소·모델이 없는 고정 화면이다.
/// 홈 툴바의 [앱 정보] → App 이 시트로 띄운다. [닫기] 는 `dismiss` 로 내리고 닫힘은 App 의 시트 바인딩 set(false) 로 간다.
/// 라이선스 행을 누르면 원문 화면을 push 한다 (화면 안 내비게이션이라 View 가 맡는다).
/// OFL 은 글꼴을 배포할 때 라이선스를 함께 싣도록 요구해서 원문 전체를 보인다 (원문은 영어 그대로).
public struct AppInfoView: View {
  @Environment(\.dismiss) private var dismiss

  public init() {}

  public var body: some View {
    NavigationStack {
      List {
        Group {
          Section {
            self.promise(HomeText.infoPromiseFree, systemImage: "heart")
            self.promise(HomeText.infoPromiseOnDevice, systemImage: "iphone")
            self.promise(HomeText.infoPromiseNoServer, systemImage: "lock")
          } header: {
            Text(HomeText.infoPromises)
          }
          Section {
            ForEach(AppFont.licenses) { license in
              NavigationLink {
                FontLicenseView(license: license)
              } label: {
                VStack(alignment: .leading, spacing: 2) {
                  Text(license.name)
                  Text(license.kind)
                    .font(.readable(.footnote))
                    .foregroundStyle(.secondary)
                }
              }
            }
          } header: {
            Text(HomeText.infoLicenses)
          } footer: {
            Text(HomeText.infoLicensesFooter)
          }
        }
        .appRowBackground()
      }
      .appScreenBackground()
      .navigationTitle(Text(HomeText.info))
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .confirmationAction) {
          Button {
            self.dismiss()
          } label: {
            Text(HomeText.infoClose)
              .font(.display(.body))
          }
        }
      }
    }
  }

  private func promise(_ text: LocalizedStringResource, systemImage: String) -> some View {
    Label {
      Text(text)
    } icon: {
      Image(systemName: systemImage)
        .foregroundStyle(AppColor.accentText)
    }
  }
}

/// 글꼴 라이선스 원문 한 장. 원문은 줄 맞춤을 지키려고 시스템 고정폭 글꼴로 보이고 고를 수 있다.
private struct FontLicenseView: View {
  let license: FontLicense

  var body: some View {
    ScrollView {
      Text(verbatim: self.license.text)
        .font(.system(.footnote, design: .monospaced))
        .textSelection(.enabled)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
    }
    .background(AppColor.background)
    .containerBackground(AppColor.background, for: .navigation)
    .navigationTitle(Text(self.license.name))
    .navigationBarTitleDisplayMode(.inline)
  }
}
