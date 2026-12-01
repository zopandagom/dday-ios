import Core
import Testing
import UIKit
@testable import DesignSystem

struct FolderIconTests {
  @Test("아이콘 에셋 이름은 서로 다르다")
  func distinctNames() {
    #expect(Set(FolderIcon.allCases.map(\.assetName)).count == FolderIcon.allCases.count)
  }

  @Test("아이콘 에셋이 DesignSystem 번들에 있고 원래 색으로 그린다 (알파 있음, 216×216 픽셀)", arguments: FolderIcon.allCases)
  func assetExists(icon: FolderIcon) throws {
    let image = try #require(UIImage(named: icon.assetName, in: .module, with: nil))
    #expect(image.renderingMode == .alwaysOriginal)
    let cgImage = try #require(image.cgImage)
    #expect(![CGImageAlphaInfo.none, .noneSkipFirst, .noneSkipLast].contains(cgImage.alphaInfo))
    #expect(cgImage.width == 216)
    #expect(cgImage.height == 216)
  }

  @Test("메뉴용 아이콘은 주어진 크기의 원래 색 이미지다", arguments: FolderIcon.allCases)
  @MainActor
  func menuImage(icon: FolderIcon) {
    let image = RenderedImageCache.image(named: icon.assetName, side: FolderIcon.menuPointSize)
    #expect(image.size == CGSize(width: FolderIcon.menuPointSize, height: FolderIcon.menuPointSize))
    #expect(image.renderingMode == .alwaysOriginal)
  }
}
