import Core
import DDayStoreInterface
import Foundation
import Testing
@testable import DDayStoreImpl

/// 쓰기 성공·기본 폴더 생성·이전 완료(또는 실패) 때만 `didChange` 를 부른다 (위젯 새로고침).
struct DDayStoreChangeNotificationTests {
  @Test("이전 커밋 1회와 기본 폴더 생성 1회를 알린다")
  func notifiesMigrationAndDefaultFolders() async throws {
    let temp = try TemporaryStoreLocation()
    defer { temp.remove() }
    // 기본 폴더 없이(메타 없음) 디데이 하나만 있는 옛 저장소.
    let legacyURL = temp.location.legacyStoreURL
    let seed = DDayStoreClientImpl(
      openContainer: { try DDayStoreClientImpl.makeContainer(url: legacyURL) },
      prepare: { _ in false }
    )
    _ = try await seed.add(Sample.draft())
    let counter = CallCounter()
    let store = DDayStoreClientImpl(location: temp.location, didChange: { counter.increment() })

    #expect(try await store.fetchAll().count == 1)

    #expect(counter.value == 2)
    #expect(try await store.fetchFolders().count == 5)
    #expect(counter.value == 2)
  }

  @Test("이전 실패도 1회 알린다 (기본 폴더가 이미 있는 옛 저장소)")
  func notifiesMigrationFailure() async throws {
    let temp = try TemporaryStoreLocation()
    defer { temp.remove() }
    try await LegacySeed.fill(at: temp.location.legacyStoreURL)
    var steps = DDayStoreMigration.Steps.live
    steps.copyItem = { _, _ in throw StepError() }
    let counter = CallCounter()
    let store = DDayStoreClientImpl(location: temp.location, steps: steps, didChange: { counter.increment() })

    #expect(try await store.fetchAll().count == 3)

    #expect(counter.value == 1)
  }

  @Test("쓰기 8종은 성공할 때마다 1회, notFound·읽기·fetchPhoto 는 알리지 않는다")
  func notifiesEachSuccessfulWrite() async throws {
    let temp = try TemporaryStoreLocation()
    defer { temp.remove() }
    let counter = CallCounter()
    let store = DDayStoreClientImpl(location: temp.location, didChange: { counter.increment() })

    // 새 설치: 처음 열 때 기본 폴더 생성 1회.
    let defaults = try await store.fetchFolders()
    #expect(counter.value == 1)

    let added = try await store.add(Sample.draft(photo: .replace(Sample.cardPhoto())))
    #expect(counter.value == 2)
    _ = try await store.update(id: added.id, Sample.draft("수정"))
    #expect(counter.value == 3)
    _ = try await store.updateTimelineFilter(id: added.id, DDayTimelineFilter(showsHundredDays: false))
    #expect(counter.value == 4)
    let folder = try await store.addFolder(DDayFolderDraft(name: .custom("여행"), color: .mint, icon: .airplane))
    #expect(counter.value == 5)
    _ = try await store.updateFolder(
      id: folder.id,
      DDayFolderDraft(name: .custom("여행2"), color: .mint, icon: .airplane)
    )
    #expect(counter.value == 6)
    _ = try await store.moveFolders(([folder] + defaults).map(\.id))
    #expect(counter.value == 7)
    _ = try await store.deleteFolder(id: folder.id, dDays: .moveToUnfiled)
    #expect(counter.value == 8)
    try await store.delete(id: added.id)
    #expect(counter.value == 9)

    // 실패·읽기는 알리지 않는다.
    await #expect(throws: DDayStoreError.notFound) {
      _ = try await store.update(id: Sample.id(99), Sample.draft())
    }
    await #expect(throws: DDayStoreError.notFound) {
      try await store.delete(id: Sample.id(99))
    }
    _ = try await store.fetchAll()
    _ = try await store.fetchFolders()
    await #expect(throws: DDayStoreError.notFound) {
      _ = try await store.fetchPhoto(id: Sample.id(99))
    }
    #expect(counter.value == 9)
  }

  @Test("saveFailed 는 알리지 않는다 (읽기 전용으로 연 컨테이너에 쓰기)")
  func doesNotNotifySaveFailure() async throws {
    let disk = try TemporaryDiskStore(name: "DDayStoreSaveFailed")
    defer { disk.remove() }
    _ = try await disk.makeStore().fetchAll()
    let url = disk.url
    let counter = CallCounter()
    let store = DDayStoreClientImpl(
      openContainer: { try DDayStoreClientImpl.makeContainer(url: url, allowsSave: false) },
      prepare: { _ in false },
      didChange: { counter.increment() }
    )

    await #expect(throws: DDayStoreError.saveFailed) {
      _ = try await store.add(Sample.draft())
    }

    #expect(counter.value == 0)
  }
}
