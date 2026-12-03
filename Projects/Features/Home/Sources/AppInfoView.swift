import Core
import DesignSystem
import SwiftUI

/// 앱 정보 시트 내용 (자기 NavigationStack 포함): 앱 약속, 개인정보 처리방침 링크(브라우저로 엶), 오픈소스 라이선스(글꼴·음력 표).
/// 저장소·모델이 없는 고정 화면이다.
/// 홈 툴바의 [앱 정보] → App 이 시트로 띄운다. [닫기] 는 `dismiss` 로 내리고 닫힘은 App 의 시트 바인딩 set(false) 로 간다.
/// 라이선스 행을 누르면 원문 화면을 push 한다 (화면 안 내비게이션이라 View 가 맡는다).
/// OFL(글꼴)·MIT(음력 표)는 배포할 때 라이선스를 함께 싣도록 요구해서 원문 전체를 보인다 (원문은 영어 그대로).
public struct AppInfoView: View {
  @Environment(\.dismiss) private var dismiss

  public init() {}

  public var body: some View {
    NavigationStack {
      List {
        Group {
          Section {
            self.promise(HomeText.infoPromiseFree, image: .heart)
            self.promise(HomeText.infoPromiseOnDevice, image: .phone)
            self.promise(HomeText.infoPromiseNoServer, image: .lock)
          } header: {
            Text(HomeText.infoPromises)
          }
          Section {
            // 시스템이 브라우저로 연다 (앱은 네트워크를 쓰지 않는다, PRODUCT §1). 주소는 스토어 privacy_url 과 같다.
            Link(destination: AppInfoLinks.privacyPolicy) {
              Text(HomeText.infoPrivacyPolicy)
            }
            .appTextButton()
          } footer: {
            Text(HomeText.infoPrivacyPolicyFooter)
          }
          Section {
            ForEach(AppFont.licenses) { license in
              self.licenseRow(name: license.name, kind: license.kind, text: license.text)
            }
            // 음력 표(Core)의 출처. MIT 가 요구하는 저작권·허가 고지다.
            self.licenseRow(
              name: HomeText.infoLicenseLunar,
              kind: HomeText.infoLicenseLunarKind,
              text: KoreanLunarCalendar.sourceLicense
            )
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

  /// 라이선스 한 행: 이름과 라이선스 이름. 누르면 원문을 push 한다.
  private func licenseRow(name: LocalizedStringResource, kind: LocalizedStringResource, text: String) -> some View {
    NavigationLink {
      LicenseTextView(name: name, text: text)
    } label: {
      VStack(alignment: .leading, spacing: 2) {
        Text(name)
        Text(kind)
          .font(.readable(.footnote))
          .foregroundStyle(.secondary)
      }
    }
  }

  private func promise(_ text: LocalizedStringResource, image: AppImage) -> some View {
    Label {
      Text(text)
    } icon: {
      AppImageIcon(image, size: 24, relativeTo: .body)
    }
  }
}

/// 라이선스 원문 한 장(글꼴 OFL·음력 표 MIT). 원문은 줄 맞춤을 지키려고 시스템 고정폭 글꼴로 보이고 고를 수 있다.
private struct LicenseTextView: View {
  let name: LocalizedStringResource
  let text: String

  var body: some View {
    ScrollView {
      Text(verbatim: self.text)
        .font(.system(.footnote, design: .monospaced))
        .textSelection(.enabled)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
    }
    .background(AppColor.background)
    .containerBackground(AppColor.background, for: .navigation)
    .navigationTitle(Text(self.name))
    .navigationBarTitleDisplayMode(.inline)
  }
}
