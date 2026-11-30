import Core
import SwiftUI
import UIKit

/// 시스템 메뉴 Picker(편집 화면 폴더 선택)의 폴더 한 줄: 아이콘 + 이름. 상태 없음.
/// 메뉴 Picker 는 라벨에서 Image 와 Text 만 꺼내 그려서 `FolderIconImage` 의 칸 크기가 빠지고, 접힌 행은 에셋 원래 크기
/// (32pt 칸)로 그린다 (iOS 27 시뮬레이터 실행 값. 펼친 메뉴는 큰 이미지만 줄이고 작은 이미지는 키우지 않는다). 그래서 아이콘을
/// 본문 글자에 맞는 크기(기본 글자 크기에서 24pt 칸, 글자 크기 설정을 따라 커짐)로 미리 그린 템플릿 이미지로 넘긴다.
/// 색 원은 메뉴가 그리지 않으므로 두지 않는다.
public struct FolderMenuLabel: View {
  private let title: Text
  private let icon: FolderIcon?
  @ScaledMetric(relativeTo: .body) private var side: CGFloat = FolderIcon.menuPointSize

  public init(name: FolderName, icon: FolderIcon) {
    self.title = name.text
    self.icon = icon
  }

  private init(title: Text) {
    self.title = title
    self.icon = nil
  }

  /// 미분류: `tray`(SF Symbol, 글자 크기를 따른다) + "미분류".
  public static var unfiled: some View {
    FolderMenuLabel(title: Text(FolderText.unfiled))
  }

  public var body: some View {
    Label {
      self.title
    } icon: {
      if let icon = self.icon {
        Image(uiImage: FolderMenuImageCache.image(for: icon, side: self.side))
      } else {
        Image(systemName: "tray")
      }
    }
  }
}

extension FolderIcon {
  /// 메뉴용 아이콘 칸 한 변의 기본값 (pt, 기본 글자 크기). 본문 글자 옆 SF Symbol 과 비슷하게 맞춘다.
  static let menuPointSize: CGFloat = 24

  /// `side` pt 정사각형으로 그린 메뉴용 템플릿 이미지. 에셋을 읽지 못하면 빈 이미지.
  func menuUIImage(side: CGFloat) -> UIImage {
    guard let asset = UIImage(named: self.assetName, in: .module, with: nil) else { return UIImage() }
    let image = UIGraphicsImageRenderer(size: CGSize(width: side, height: side)).image { _ in
      asset.draw(in: CGRect(x: 0, y: 0, width: side, height: side))
    }
    return image.withRenderingMode(.alwaysTemplate)
  }
}

/// 메뉴용 아이콘 이미지 캐시 (아이콘·칸 크기별로 한 번만 그린다). View body 에서만 쓰므로 메인 액터에 둔다.
/// 키는 아이콘 12개 × 글자 크기 설정 단계 수라 작아서 지우지 않는다.
@MainActor
enum FolderMenuImageCache {
  private struct Key: Hashable {
    let icon: FolderIcon
    let side: CGFloat
  }

  private static var images: [Key: UIImage] = [:]

  static func image(for icon: FolderIcon, side: CGFloat) -> UIImage {
    let key = Key(icon: icon, side: side)
    if let image = self.images[key] {
      return image
    }
    let image = icon.menuUIImage(side: side)
    self.images[key] = image
    return image
  }
}
