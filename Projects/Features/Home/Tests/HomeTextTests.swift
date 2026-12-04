import Core
import Foundation
import Testing
@testable import HomeFeature

struct HomeTextTests {
  static let korean = Locale(identifier: "ko_KR")
  static let english = Locale(identifier: "en_US")

  func text(_ resource: LocalizedStringResource, _ locale: Locale) -> String {
    var resource = resource
    resource.locale = locale
    return String(localized: resource)
  }

  @Test(
    "카운트 문구",
    arguments: [
      (DDayCountLabel.daysLeft(3), "D-3", "D-3"),
      (.dDay, "D-DAY", "D-DAY"),
      (.daysPassed(10), "D+10", "D+10"),
      (.dayNumber(1), "1일째", "Day 1"),
      (.dayNumber(11), "11일째", "Day 11"),
      (.unavailable, "확인 필요", "Check Date"),
    ]
  )
  func count(label: DDayCountLabel, korean: String, english: String) {
    #expect(self.text(HomeText.count(label), Self.korean) == korean)
    #expect(self.text(HomeText.count(label), Self.english) == english)
  }

  @Test(
    "앱 정보 문구 (ko·en)",
    arguments: [
      (HomeText.info, "앱 정보", "About"),
      (HomeText.infoClose, "닫기", "Close"),
      (HomeText.infoPromises, "약속", "Our Promise"),
      (HomeText.infoPromiseFree, "완전 무료, 광고 없음", "Completely free, no ads"),
      (HomeText.infoPromiseOnDevice, "디데이와 사진은 이 기기 안에만 저장해요", "Your D-Days and photos are saved only on this device"),
      (
        HomeText.infoPromiseNoServer,
        "로그인·서버 없이, 직접 공유한 디데이 링크만 밖으로 나가요",
        "No sign-in, no servers: only D-Day links you share leave your device"
      ),
      (HomeText.infoLicenses, "오픈소스 라이선스", "Open Source Licenses"),
      (
        HomeText.infoLicensesFooter,
        "앱에 들어 있는 글꼴·음력 데이터와 그 라이선스예요.",
        "Fonts and lunar calendar data included in the app, and their licenses."
      ),
      (HomeText.infoLicenseLunar, "음력 데이터", "Korean Lunar Calendar Data"),
      (
        HomeText.infoLicenseLunarKind,
        "korean-lunar-calendar · MIT 라이선스",
        "korean-lunar-calendar · MIT License"
      ),
      (HomeText.infoPrivacyPolicy, "개인정보 처리방침", "Privacy Policy"),
      (
        HomeText.infoPrivacyPolicyFooter,
        "브라우저에서 열려요. 앱이 이 기기에 무엇을 저장하는지 적혀 있어요.",
        "Opens in your browser. It explains what the app saves on this device."
      ),
    ]
  )
  func infoTexts(resource: LocalizedStringResource, korean: String, english: String) {
    #expect(self.text(resource, Self.korean) == korean)
    #expect(self.text(resource, Self.english) == english)
  }

  @Test("상세 툴바 [공유] 접근성 라벨 (ko·en)")
  func detailShare() {
    #expect(self.text(HomeText.detailShare, Self.korean) == "공유")
    #expect(self.text(HomeText.detailShare, Self.english) == "Share")
  }

  @Test(
    "큰 수에 자릿수 구분 기호를 넣지 않는다",
    arguments: [
      (DDayCountLabel.daysPassed(1234), "D+1234", "D+1234"),
      (.dayNumber(12345), "12345일째", "Day 12345"),
    ]
  )
  func largeNumbersHaveNoGrouping(label: DDayCountLabel, korean: String, english: String) {
    #expect(self.text(HomeText.count(label), Self.korean) == korean)
    #expect(self.text(HomeText.count(label), Self.english) == english)
  }

  @Test(
    "양력 날짜는 기기 시간대와 무관하게 그 날짜 그대로",
    arguments: [
      (2027, 2, 7, "2027년 2월 7일", "February 7, 2027"),
      (2026, 12, 31, "2026년 12월 31일", "December 31, 2026"),
      (2027, 1, 1, "2027년 1월 1일", "January 1, 2027"),
      (2028, 2, 29, "2028년 2월 29일", "February 29, 2028"),
    ]
  )
  func solarDate(year: Int, month: Int, day: Int, korean: String, english: String) throws {
    let date = try DDayDate.solar(#require(CalendarDay(year: year, month: month, day: day)))
    #expect(HomeText.dateText(date, locale: Self.korean) == korean)
    #expect(HomeText.dateText(date, locale: Self.english) == english)
  }

  @Test("음력 날짜와 윤달")
  func lunarDate() {
    let normal = DDayDate.lunar(LunarDate(year: 2027, month: 8, day: 15))
    let leap = DDayDate.lunar(LunarDate(year: 2025, month: 6, day: 1, isLeapMonth: true))

    #expect(HomeText.dateText(normal, locale: Self.korean) == "음력 2027년 8월 15일")
    #expect(HomeText.dateText(normal, locale: Self.english) == "Lunar 8/15/2027")
    #expect(HomeText.dateText(leap, locale: Self.korean) == "음력 2025년 윤6월 1일")
    #expect(HomeText.dateText(leap, locale: Self.english) == "Lunar leap 6/1/2025")
  }

  @Test("날짜가 없으면 지원하지 않는 날짜 문구")
  func unavailableDate() {
    #expect(HomeText.dateText(nil, locale: Self.korean) == "지원하지 않는 날짜예요")
    #expect(HomeText.dateText(nil, locale: Self.english) == "Unsupported date")
  }

  @Test(
    "상세의 반복 문구",
    arguments: [
      (RepeatRule.none, "반복 없음", "Never"),
      (.yearly, "매년", "Every Year"),
    ]
  )
  func repeatText(rule: RepeatRule, korean: String, english: String) {
    #expect(self.text(HomeText.repeatText(rule), Self.korean) == korean)
    #expect(self.text(HomeText.repeatText(rule), Self.english) == english)
  }

  @Test(
    "상세의 세는 방식 문구",
    arguments: [
      (CountingStyle.dDay, "남은 날 (D-day)", "Days Left (D-Day)"),
      (.dPlus, "지난 날 (D+)", "Days Since (D+)"),
      (.dayOne, "지난 날 (D+) · 시작일을 1일로", "Days Since (D+) · Start Date as Day 1"),
    ]
  )
  func countingText(style: CountingStyle, korean: String, english: String) {
    #expect(self.text(HomeText.countingText(style), Self.korean) == korean)
    #expect(self.text(HomeText.countingText(style), Self.english) == english)
  }

  @Test("상세의 세는 방식 문구: D-day 당일을 1일로 세기")
  func countingTextIncludesStartDay() {
    let resource = HomeText.countingText(.dDay, includesStartDay: true)
    #expect(self.text(resource, Self.korean) == "남은 날 (D-day) · 당일을 1일로")
    #expect(self.text(resource, Self.english) == "Days Left (D-Day) · D-Day as Day 1")
    // 끄면 지금 문구 그대로. 정규화된 schedule 에서는 D-day 가 아니면 늘 false 다.
    #expect(self.text(HomeText.countingText(.dDay, includesStartDay: false), Self.korean) == "남은 날 (D-day)")
  }

  @Test(
    "폴더 칩·필터 빈 화면·상세 폴더 문구",
    arguments: [
      (HomeText.filterAll, "전체", "All"),
      (HomeText.filterEmptyFolderTitle, "이 폴더에 디데이가 없어요", "No D-Days in This Folder"),
      (HomeText.filterEmptyUnfiledTitle, "미분류 디데이가 없어요", "No Unfiled D-Days"),
      (HomeText.filterEmptyFolderMessage, "[+] 를 눌러 이 폴더에 디데이를 추가해 보세요", "Tap + to add a D-Day to this folder"),
      (HomeText.filterEmptyUnfiledMessage, "폴더에 넣지 않은 디데이가 여기에 보여요", "D-Days without a folder show up here"),
      (HomeText.detailFolder, "폴더", "Folder"),
    ]
  )
  func folderTexts(resource: LocalizedStringResource, korean: String, english: String) {
    #expect(self.text(resource, Self.korean) == korean)
    #expect(self.text(resource, Self.english) == english)
  }

  @Test("음력 날짜 아래의 양력 줄은 양력 날짜와 같은 형식")
  func detailSolarDate() {
    let day = HomeSample.day(2027, 2, 7)

    #expect(HomeText.detailSolarDate(day, locale: Self.korean) == "양력 2027년 2월 7일")
    #expect(HomeText.detailSolarDate(day, locale: Self.english) == "Solar February 7, 2027")
    #expect(HomeText
      .detailSolarDate(day, locale: Self.korean) == "양력 \(HomeText.dateText(.solar(day), locale: Self.korean))")
  }
}
