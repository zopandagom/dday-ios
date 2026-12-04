#if DEBUG
  import Core
  import DDayStoreInterface

  // 촬영용 샘플 디데이 (지어낸 것, 실존 인물·개인정보 없음). 날짜는 고정 오늘 2026-12-12 기준으로 골랐다.
  // 문구는 String Catalog 밖의 평범한 리터럴이다: PRODUCT §3 "문구는 String Catalog" 행의 개발용 문구 예외
  // (Example 데모 앱 시나리오 이름과 같은 DEBUG 전용 개발 도구 문구)이고, 카탈로그에 넣으면 Release 번들에 남는다.

  /// 샘플 사진 한 장: 펠트 아이콘 둘(큰 것·작은 것)과 배경 그라데이션 색 둘.
  struct ScreenshotPhotoSpec {
    let largeIcon: FolderIcon
    let smallIcon: FolderIcon
    let startColor: FolderColor
    let endColor: FolderColor
  }

  /// 샘플 디데이 하나가 들어갈 폴더.
  enum ScreenshotSampleFolder {
    case system(DefaultFolder)
    /// 샘플이 새로 만드는 폴더 (`ScreenshotSamples.travelFolder`).
    case travel
  }

  /// 위젯 장면에서 샘플 디데이가 놓일 칸 (`ScreenshotWidgetBoard`).
  enum ScreenshotWidgetSlot: CaseIterable {
    /// 첫 줄 왼쪽 작게.
    case leadingSmall
    /// 첫 줄 오른쪽 작게.
    case trailingSmall
    /// 중간.
    case medium
  }

  /// 샘플 디데이 하나 (폴더 id·사진은 장면 진행이 채운다).
  struct ScreenshotSample {
    let title: String
    let schedule: DDaySchedule
    let folder: ScreenshotSampleFolder
    let showsAge: Bool
    let photo: ScreenshotPhotoSpec?
    /// 상세·기념일 목록·편집 장면에 쓰는 대표 디데이.
    let isFeatured: Bool
    /// 위젯 장면에서 놓일 칸 (칸마다 하나뿐, 사진 있는 디데이만).
    let widgetSlot: ScreenshotWidgetSlot?
  }

  enum ScreenshotSamples {
    /// 샘플이 만드는 폴더 (기본 폴더 5개 다음).
    static func travelFolder(isKorean: Bool) -> DDayFolderDraft {
      DDayFolderDraft(name: .custom(isKorean ? "여행" : "Travel"), color: .aqua, icon: .airplane)
    }

    /// 홈 정렬(다가오는 → 세는 중)과 같은 순서. 대표는 하나뿐이고, 위젯 칸마다 디데이 하나다.
    static func dDays(isKorean: Bool) -> [ScreenshotSample] {
      self.upcoming(isKorean: isKorean) + self.counting(isKorean: isKorean)
    }

    /// 다가오는 디데이 (D-day·D-n).
    private static func upcoming(isKorean: Bool) -> [ScreenshotSample] {
      [
        self.sample(
          isKorean ? "다온이 결혼식" : "Mia & Leo's Wedding",
          .day(2026, 12, 12),
          folder: .system(.friend),
          photo: ScreenshotPhotoSpec(largeIcon: .ring, smallIcon: .flower, startColor: .skyBlue, endColor: .cream)
        ),
        // 한국어는 음력 생신(2026년에는 양력 12-17), 영어는 같은 날의 양력 생일.
        self.sample(
          isKorean ? "엄마 생신" : "Mom's Birthday",
          isKorean ? .lunar(LunarDate(year: 1968, month: 11, day: 9)) : .day(1968, 12, 17),
          repeatRule: .yearly,
          folder: .system(.family)
        ),
        self.sample(
          isKorean ? "크리스마스 데이트" : "Christmas Date",
          .day(2026, 12, 25),
          folder: .system(.couple),
          photo: ScreenshotPhotoSpec(
            largeIcon: .gift, smallIcon: .sparkles, startColor: .blushPink, endColor: .cherryBlossom
          ),
          widgetSlot: .trailingSmall
        ),
        self.sample(
          isKorean ? "새해 첫날" : "New Year's Day",
          .day(2026, 1, 1),
          repeatRule: .yearly,
          folder: .system(.other)
        ),
        self.sample(
          isKorean ? "지수 생일" : "Emma's Birthday",
          .day(2000, 1, 8),
          repeatRule: .yearly,
          folder: .system(.birthday),
          showsAge: true,
          photo: ScreenshotPhotoSpec(largeIcon: .cake, smallIcon: .gift, startColor: .peach, endColor: .butter),
          widgetSlot: .medium
        ),
        self.sample(
          isKorean ? "제주 여행" : "Beach Trip",
          .day(2027, 2, 5),
          folder: .travel,
          photo: ScreenshotPhotoSpec(largeIcon: .airplane, smallIcon: .camera, startColor: .aqua, endColor: .powderBlue)
        ),
      ]
    }

    /// 세는 중인 디데이 (1일째·D+n).
    private static func counting(isKorean: Bool) -> [ScreenshotSample] {
      [
        self.sample(
          isKorean ? "우리 사귄 날" : "Our First Day",
          .day(2025, 8, 8),
          countingStyle: .dayOne,
          folder: .system(.couple),
          photo: ScreenshotPhotoSpec(largeIcon: .heart, smallIcon: .ring, startColor: .blushPink, endColor: .peach),
          isFeatured: true,
          widgetSlot: .leadingSmall
        ),
        self.sample(
          isKorean ? "코코 온 날" : "Coco Came Home",
          .day(2024, 5, 3),
          countingStyle: .dPlus,
          folder: .system(.family),
          photo: ScreenshotPhotoSpec(largeIcon: .pawprint, smallIcon: .heart, startColor: .mint, endColor: .pistachio)
        ),
      ]
    }

    private static func sample(
      _ title: String,
      _ date: DDayDate?,
      repeatRule: RepeatRule = .none,
      countingStyle: CountingStyle = .dDay,
      folder: ScreenshotSampleFolder,
      showsAge: Bool = false,
      photo: ScreenshotPhotoSpec? = nil,
      isFeatured: Bool = false,
      widgetSlot: ScreenshotWidgetSlot? = nil
    ) -> ScreenshotSample {
      // 날짜는 모두 있는 날이라 nil 이 오지 않는다. 오면 고정 오늘로 둔다 (강제 언래핑하지 않는다).
      let date = date ?? .solar(ScreenshotScenario.today)
      return ScreenshotSample(
        title: title,
        schedule: DDaySchedule(date: date, repeatRule: repeatRule, countingStyle: countingStyle),
        folder: folder,
        showsAge: showsAge,
        photo: photo,
        isFeatured: isFeatured,
        widgetSlot: widgetSlot
      )
    }
  }

  private extension DDayDate? {
    /// 양력 날짜 (없는 날이면 nil). `DDayDate.solar` 와 헷갈리지 않게 이름을 달리한다.
    static func day(_ year: Int, _ month: Int, _ day: Int) -> DDayDate? {
      CalendarDay(year: year, month: month, day: day).map(DDayDate.solar)
    }
  }
#endif
