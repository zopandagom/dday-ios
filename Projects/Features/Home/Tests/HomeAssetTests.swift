import Core
import Testing
import UIKit
@testable import HomeFeature

struct HomeAssetTests {
  @Test("기본 배경 에셋이 Feature 번들에 있다 (3:2, 1200×800 픽셀)")
  func defaultCardBackgroundIsInBundle() throws {
    let image = try #require(UIImage(
      named: HomeAsset.defaultCardBackground,
      in: HomeFeatureResources.bundle,
      with: nil
    ))
    #expect(image.size.width > 0)
    #expect(image.size.width == image.size.height * 1.5)
    #expect(image.cgImage?.width == 1200)
    #expect(image.cgImage?.height == 800)
  }

  @Test(
    "폴더 색 배경(미분류는 기본 배경) 에셋이 Feature 번들에 있다 (3:2, 1200×800 픽셀)",
    arguments: [nil] + FolderColor.allCases.map(Optional.some)
  )
  func cardBackgroundIsInBundle(color: FolderColor?) throws {
    let image = try #require(UIImage(
      named: HomeAsset.cardBackground(for: color),
      in: HomeFeatureResources.bundle,
      with: nil
    ))
    #expect(image.size.width > 0)
    #expect(image.size.width == image.size.height * 1.5)
    #expect(image.cgImage?.width == 1200)
    #expect(image.cgImage?.height == 800)
  }

  @Test("미분류는 기본 배경 이름이고 폴더 색 배경 이름(색마다 하나)은 서로 다르다")
  func cardBackgroundNames() {
    #expect(HomeAsset.cardBackground(for: nil) == HomeAsset.defaultCardBackground)
    let names = FolderColor.allCases.map { HomeAsset.cardBackground(for: $0) }
    #expect(Set(names).count == FolderColor.allCases.count)
    #expect(!names.contains(HomeAsset.defaultCardBackground))
  }

  @Test("빈 화면 일러스트가 Feature 번들에 있고 알파 채널(투명 배경)이 있다 (480×480 픽셀)")
  func emptyIllustrationIsInBundleWithAlpha() throws {
    let image = try #require(UIImage(
      named: HomeAsset.emptyIllustration,
      in: HomeFeatureResources.bundle,
      with: nil
    ))
    #expect(image.size.width > 0)
    let alphaInfo = try #require(image.cgImage?.alphaInfo)
    #expect(![CGImageAlphaInfo.none, .noneSkipFirst, .noneSkipLast].contains(alphaInfo))
    #expect(image.cgImage?.width == 480)
    #expect(image.cgImage?.height == 480)
  }

  @Test("빈 화면 일러스트 이름은 배경 이름들과 다르다")
  func emptyIllustrationNameIsDistinct() {
    let backgrounds = [nil] + FolderColor.allCases.map(Optional.some)
    let names = Set(backgrounds.map { HomeAsset.cardBackground(for: $0) })
    #expect(!names.contains(HomeAsset.emptyIllustration))
  }
}
