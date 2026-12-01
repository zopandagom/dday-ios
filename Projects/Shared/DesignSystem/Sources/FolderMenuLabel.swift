import Core
import SwiftUI
import UIKit

/// 시스템 메뉴 Picker(편집 화면 폴더 선택)의 폴더 한 줄: 아이콘 + 이름. 상태 없음.
/// 메뉴 Picker 는 라벨에서 Image 와 Text 만 꺼내 그려서 `FolderIconImage` 의 칸 크기가 빠지고, 접힌 행은 에셋 원래 크기
/// (내재 크기)로 그린다 (iOS 27 시뮬레이터 실행 값. 펼친 메뉴는 큰 이미지만 줄이고 작은 이미지는 키우지 않는다). 그래서 아이콘을
/// 본문 글자에 맞는 크기(기본 글자 크기에서 24pt 칸, 글자 크기 설정을 따라 커짐)로 미리 그린 원래 색 이미지
/// (`RenderedImageCache`)로 넘긴다. 색 원은 메뉴가 그리지 않으므로 두지 않는다. 막혀 있으면(편집 화면 저장·삭제 중) 글자처럼
/// 흐려지게 `AppTheme.disabledOpacity` 로 흐리게 그린 이미지를 넘긴다 (원래 색 이미지는 시스템이 막힌 색으로 칠하지 않는다).
public struct FolderMenuLabel: View {
  private let title: Text
  private let assetName: String
  @ScaledMetric(relativeTo: .body) private var side: CGFloat = FolderIcon.menuPointSize
  @Environment(\.isEnabled) private var isEnabled

  public init(name: FolderName, icon: FolderIcon) {
    self.init(title: name.text, assetName: icon.assetName)
  }

  private init(title: Text, assetName: String) {
    self.title = title
    self.assetName = assetName
  }

  /// 미분류: 미분류 아이콘(`AppImage.folderUnfiled`) + "미분류".
  public static var unfiled: some View {
    FolderMenuLabel(title: Text(FolderText.unfiled), assetName: AppImage.folderUnfiled.assetName)
  }

  public var body: some View {
    Label {
      self.title
    } icon: {
      Image(uiImage: RenderedImageCache.image(named: self.assetName, side: self.side, dimmed: !self.isEnabled))
        .renderingMode(.original)
    }
  }
}

extension FolderIcon {
  /// 메뉴용 아이콘 칸 한 변의 기본값 (pt, 기본 글자 크기). 본문 글자 옆 아이콘 크기에 맞춘다.
  static let menuPointSize: CGFloat = 24
}
