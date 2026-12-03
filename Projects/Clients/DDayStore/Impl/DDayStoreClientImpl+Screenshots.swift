#if DEBUG
  import SwiftData

  public extension DDayStoreClientImpl {
    /// App 스크린샷 촬영 모드 전용 메모리 저장소 (DEBUG 빌드에만 있다). 기기 디스크의 `DDay.store` 를 열지 않는다.
    /// 기본 폴더 5개는 일반 저장소처럼 첫 호출에서 만든다. 앱을 끄면 사라진다.
    /// 샘플 디데이는 넣지 않는다: App 의 촬영 코드(`Projects/App/Sources/Screenshots`)가 public API 로 채운다.
    static func inMemoryForScreenshots() -> DDayStoreClientImpl {
      DDayStoreClientImpl(openContainer: { try Self.makeContainer(isStoredInMemoryOnly: true) })
    }
  }
#endif
