import Testing
import UIKit
@testable import OnboardingFeature

struct OnboardingAssetTests {
  @Test("세 장의 일러스트 이름은 서로 다르다")
  func namesAreDistinct() {
    let names = OnboardingPage.allCases.map(OnboardingAsset.illustration(for:))
    #expect(Set(names).count == OnboardingPage.allCases.count)
  }

  @Test("장마다 일러스트가 Feature 번들에 있고 투명 배경(알파 채널)인 한 변 840픽셀 이하 정사각형이다", arguments: OnboardingPage.allCases)
  func illustrationIsInBundleWithAlpha(page: OnboardingPage) throws {
    let image = try #require(UIImage(
      named: OnboardingAsset.illustration(for: page),
      in: OnboardingFeatureResources.bundle,
      with: nil
    ))
    #expect(image.size.width > 0)
    let alphaInfo = try #require(image.cgImage?.alphaInfo)
    #expect(![CGImageAlphaInfo.none, .noneSkipFirst, .noneSkipLast].contains(alphaInfo))
    let cgImage = try #require(image.cgImage)
    #expect(cgImage.width == cgImage.height)
    #expect(cgImage.width <= 840)
  }
}
