import Core

/// Home 의 에셋 이름 (`Sources/Assets.xcassets`). 이름은 여기 한 곳에만 쓴다.
enum HomeAsset {
  /// 미분류(사진 없음)의 기본 배경 (1200×800 JPEG).
  static let defaultCardBackground = "DefaultCardBackground"

  /// 디데이가 하나도 없을 때 빈 화면 일러스트 (투명 배경 PNG, 라이트·다크 공용).
  static let emptyIllustration = "HomeEmptyIllustration"

  /// 사진이 없는 카드·상세의 폴더 색 배경 (그 폴더 색의 펠트 사진, 1200×800 JPEG).
  /// nil(미분류)이면 `defaultCardBackground`.
  static func cardBackground(for color: FolderColor?) -> String {
    guard let color else { return self.defaultCardBackground }
    return color.cardBackgroundAssetName
  }
}

private extension FolderColor {
  /// 폴더 색 배경 에셋 이름 (`FolderBackground<Color>`). 색이 20개라 switch 를 함수에 두면 cyclomatic_complexity 에
  /// 걸려 계산 속성에 둔다.
  var cardBackgroundAssetName: String {
    switch self {
    case .blushPink: "FolderBackgroundBlushPink"
    case .cherryBlossom: "FolderBackgroundCherryBlossom"
    case .rose: "FolderBackgroundRose"
    case .coral: "FolderBackgroundCoral"
    case .peach: "FolderBackgroundPeach"
    case .tangerine: "FolderBackgroundTangerine"
    case .butter: "FolderBackgroundButter"
    case .cream: "FolderBackgroundCream"
    case .latte: "FolderBackgroundLatte"
    case .pistachio: "FolderBackgroundPistachio"
    case .sage: "FolderBackgroundSage"
    case .mint: "FolderBackgroundMint"
    case .aqua: "FolderBackgroundAqua"
    case .powderBlue: "FolderBackgroundPowderBlue"
    case .skyBlue: "FolderBackgroundSkyBlue"
    case .periwinkle: "FolderBackgroundPeriwinkle"
    case .lavender: "FolderBackgroundLavender"
    case .lilac: "FolderBackgroundLilac"
    case .mauve: "FolderBackgroundMauve"
    case .cloud: "FolderBackgroundCloud"
    }
  }
}
