import AppPreferencesImpl
import AppPreferencesInterface
import DDayStoreImpl
import DDayStoreInterface

/// 위젯 프로세스의 저장소 입구. 프로세스에 하나라 컨테이너 캐시를 타임라인 제공자·설정 질의가 함께 쓴다.
/// App Group 저장소를 읽기 전용으로 열고, 파일이 없으면(앱을 아직 열지 않음·이전 전) 열지 않고 `.loadFailed` 를 돌려준다.
/// 달력 위젯이 넘겨 둔 달은 확장 자기 저장 공간에 둔다 (docs/PRODUCT.md §2 "위젯").
enum WidgetStore {
  static let reader: any DDayStoreReader = DDayStoreClientImpl.sharedReader()
  /// 인자 없음 = 이 확장 프로세스의 `UserDefaults.standard`(확장 자기 컨테이너). App Group suite 를 넘기지 않는다:
  /// 앱은 이 값을 읽지 않고, 앱 설정 값과 섞이지 않는다.
  static let calendarMonthStore: any CalendarWidgetMonthStore = AppPreferencesClientImpl()
}
