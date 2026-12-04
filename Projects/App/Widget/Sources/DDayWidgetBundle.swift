import SwiftUI
import WidgetKit

/// 위젯 확장 진입점 (App 모듈의 두 번째 조립 지점, docs/PRODUCT.md §2 "위젯").
/// 화면·규칙은 WidgetFeature 에 있고, 여기에는 WidgetKit 진입점·AppIntents 설정·달력 버튼 intent·타임라인 제공자만 둔다.
/// 저장소는 읽기 전용 입구(`WidgetStore.reader`)로만 열고, 달력 위젯이 넘겨 둔 달은 확장 자기 저장 공간
/// (`WidgetStore.calendarMonthStore`)에 둔다.
@main
struct DDayWidgetBundle: WidgetBundle {
  var body: some Widget {
    DDayWidget()
    DDayCalendarWidget()
  }
}
