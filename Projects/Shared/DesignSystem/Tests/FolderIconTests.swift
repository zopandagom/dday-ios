import Core
import Testing
import UIKit
@testable import DesignSystem

struct FolderIconTests {
  @Test("아이콘 에셋 이름은 서로 다르다")
  func distinctNames() {
    #expect(Set(FolderIcon.allCases.map(\.assetName)).count == FolderIcon.allCases.count)
  }

  @Test("아이콘 에셋이 DesignSystem 번들에 있고 템플릿으로 그린다", arguments: FolderIcon.allCases)
  func assetExists(icon: FolderIcon) throws {
    let image = try #require(UIImage(named: icon.assetName, in: .module, with: nil))
    #expect(image.renderingMode == .alwaysTemplate)
  }

  @Test("메뉴용 아이콘은 주어진 크기의 템플릿 이미지다", arguments: FolderIcon.allCases)
  func menuImage(icon: FolderIcon) {
    let image = icon.menuUIImage(side: FolderIcon.menuPointSize)
    #expect(image.size == CGSize(width: FolderIcon.menuPointSize, height: FolderIcon.menuPointSize))
    #expect(image.renderingMode == .alwaysTemplate)
  }

  @Test("메뉴용 아이콘 캐시는 같은 아이콘·크기면 같은 이미지를, 크기가 다르면 그 크기 이미지를 준다")
  @MainActor
  func menuImageCache() {
    let first = FolderMenuImageCache.image(for: .heart, side: 24)
    #expect(FolderMenuImageCache.image(for: .heart, side: 24) === first)
    let larger = FolderMenuImageCache.image(for: .heart, side: 30)
    #expect(larger !== first)
    #expect(larger.size == CGSize(width: 30, height: 30))
  }
}
