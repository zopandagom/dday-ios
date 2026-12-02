import Core
import Testing

struct DefaultFolderTests {
  @Test(
    "기본 폴더의 색·아이콘·순서",
    arguments: [
      (DefaultFolder.birthday, FolderColor.peach, FolderIcon.cake, 0),
      (.family, .mint, .house, 1),
      (.couple, .blushPink, .heart, 2),
      (.friend, .skyBlue, .friends, 3),
      (.other, .lavender, .star, 4),
    ]
  )
  func values(folder: DefaultFolder, color: FolderColor, icon: FolderIcon, order: Int) {
    #expect(folder.color == color)
    #expect(folder.icon == icon)
    #expect(folder.order == order)
  }

  @Test("순서는 allCases 의 index 이고, 아이콘은 서로 다르다")
  func orderAndDistinctIcons() {
    #expect(DefaultFolder.allCases.map(\.order) == Array(DefaultFolder.allCases.indices))
    #expect(Set(DefaultFolder.allCases.map(\.icon)).count == DefaultFolder.allCases.count)
  }

  @Test("rawValue 목록이 고정되어 있다")
  func rawValues() {
    #expect(FolderColor.allCases.map(\.rawValue) == [
      "blushPink", "cherryBlossom", "rose", "coral", "peach",
      "tangerine", "butter", "cream", "latte", "pistachio",
      "sage", "mint", "aqua", "powderBlue", "skyBlue",
      "periwinkle", "lavender", "lilac", "mauve", "cloud",
    ])
    #expect(FolderIcon.allCases.map(\.rawValue) == [
      "cake", "house", "heart", "friends", "star", "gift",
      "ring", "flower", "airplane", "car", "ticket", "musicNote",
      "coffee", "camera", "graduationCap", "book", "exam", "briefcase",
      "piggyBank", "hospital", "babyBottle", "dumbbell", "pawprint", "sparkles",
    ])
    #expect(DefaultFolder.allCases.map(\.rawValue) == ["birthday", "family", "couple", "friend", "other"])
  }

  @Test("아이콘은 24개, 색은 20개다")
  func counts() {
    #expect(FolderIcon.allCases.count == 24)
    #expect(FolderColor.allCases.count == 20)
  }
}
