import Core
import DDayStoreInterface
import Foundation

/// 저장소에서 한 번 읽어 디데이 위젯 항목들을 만든다.
///
/// - 읽기 순서: `fetchAllWithoutPhotos` → `fetchFolders` (홈과 같다). 둘 중 하나라도 실패면 `isMigrationFailed()` 로 이유를
///   골라 `unavailable(이유)` 항목 하나(`date: now`)와 `reloadAfter = now + 15분`.
/// - 성공이면 `DDayWidgetSchedule.entryDates` 마다 그 날을 오늘로 `DDayWidgetContentBuilder.content` 를 만든다.
/// - 사진 하나만(메모리): `photoPixelSize` 가 있고 첫 항목이 `.dDay` 면 그 디데이 하나만 `DDayWidgetPhotoLoader` 로 읽어
///   첫 항목과 같은 디데이를 보이는 이어진 항목들에 같은 사진을 넣는다. 처음으로 다른 내용(자동 선택이 자정에 바뀜)이
///   나오면 그 항목까지(사진 없음 → 폴더 배경) 넣고 뒤는 버리며 `reloadAfter` 를 그 항목 시각으로 한다(그때 다시 만들어
///   새 디데이의 사진을 읽는다). 바뀌지 않으면 `reloadAfter` nil(.atEnd). 그래서 한 타임라인의 디코딩된 사진은 많아야 하나다.
/// - 취소: WidgetKit 이 provider Task 를 취소해도 저장소 호출은 끝까지 간다. 결과를 버려도 저장소는 바뀌지 않는다.
public enum DDayWidgetLoader {
  public struct Result: Sendable {
    public let entries: [DDayWidgetEntry]
    /// 다시 만들 시각. nil 이면 마지막 항목 뒤(.atEnd).
    public let reloadAfter: Date?
  }

  /// - Parameter photoPixelSize: 사진을 그리는 크기(작게·중간)면 `DDayWidgetPhotoLoader.maxPixelSize`,
  ///   잠금 화면이면 nil (사진을 읽지 않는다).
  public static func load(
    reader: any DDayStoreReader,
    selection: DDayWidgetSelection,
    photoPixelSize: Int?,
    now: Date,
    timeZone: TimeZone
  ) async -> Result {
    let dDays: [DDay]
    let folders: [DDayFolder]
    do throws(DDayStoreError) {
      dDays = try await reader.fetchAllWithoutPhotos()
      folders = try await reader.fetchFolders()
    } catch {
      let reason = await WidgetStoreFailure.reason(reader: reader)
      return Result(
        entries: [DDayWidgetEntry(date: now, day: CalendarDay(now, in: timeZone), content: .unavailable(reason))],
        reloadAfter: DDayWidgetSchedule.retryDate(after: now)
      )
    }
    let entries = DDayWidgetSchedule.entryDates(now: now, timeZone: timeZone).map { date, day in
      DDayWidgetEntry(
        date: date,
        day: day,
        content: DDayWidgetContentBuilder.content(dDays: dDays, folders: folders, selection: selection, today: day)
      )
    }
    guard let photoPixelSize, case let .dDay(first) = entries.first?.content else {
      return Result(entries: entries, reloadAfter: nil)
    }
    let photo = await DDayWidgetPhotoLoader.photo(for: first.dDay.id, reader: reader, maxPixelSize: photoPixelSize)
    var withPhoto: [DDayWidgetEntry] = []
    for entry in entries {
      guard case let .dDay(item) = entry.content, item.dDay.id == first.dDay.id else {
        // 보이는 디데이가 바뀌는 항목: 사진 없이 넣고 그 시각에 다시 만든다.
        withPhoto.append(entry)
        return Result(entries: withPhoto, reloadAfter: entry.date)
      }
      withPhoto.append(DDayWidgetEntry(date: entry.date, day: entry.day, content: .dDay(item.withPhoto(photo))))
    }
    return Result(entries: withPhoto, reloadAfter: nil)
  }
}

/// 보일 디데이 하나의 사진을 읽어 줄인다. 실패는 던지지 않고 대체·nil 로 바꾼다 (위젯 전체를 `unavailable` 로 만들지 않는다).
///
/// 1. 압축본(`fetchPhoto`) → `ImageDownsampling.downsample(maxPixelSize:)` → `.full`.
/// 2. 1이 nil(사진 없음·압축본 없음)·던짐·줄이기 실패면 썸네일(`fetchThumbnail`) → 같은 함수(400px 라 키우지 않는다) → `.thumbnail`.
/// 3. 2도 nil·던짐·디코딩 실패면 nil → 폴더 배경.
/// 압축본 Data 는 함수 안 지역 값이라 디코딩 뒤 놓는다. 다른 디데이의 사진·썸네일은 읽지 않는다.
public enum DDayWidgetPhotoLoader {
  /// 줄일 긴 변 (px). 3:2 압축본이면 800×533 이라 가장 큰 iPhone 의 작게 위젯(@3x 약 510px)을 확대 없이 채운다.
  public static let maxPixelSize = 800

  public static func photo(for id: UUID, reader: any DDayStoreReader, maxPixelSize: Int) async -> DDayWidgetPhoto? {
    if let data = try? await reader.fetchPhoto(id: id),
       let image = ImageDownsampling.downsample(data, maxPixelSize: maxPixelSize)
    {
      return DDayWidgetPhoto(image: image, source: .full)
    }
    if let data = try? await reader.fetchThumbnail(id: id),
       let image = ImageDownsampling.downsample(data, maxPixelSize: maxPixelSize)
    {
      return DDayWidgetPhoto(image: image, source: .thumbnail)
    }
    return nil
  }
}

/// 읽기 실패의 이유 고르기 (디데이·달력 로더가 같이 쓴다).
enum WidgetStoreFailure {
  static func reason(reader: any DDayStoreReader) async -> DDayWidgetContent.UnavailableReason {
    await reader.isMigrationFailed() ? .migrationFailed : .openApp
  }
}
