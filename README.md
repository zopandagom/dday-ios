# 디데이 — 사진 기념일

소중한 날을 **사진 카드**로 모아 세어 주는 iOS 디데이 앱입니다. 2026년 12월 App Store 에 출시했습니다.
생일·기념일·시험 날짜를 폴더로 묶어 보고, 디데이마다 사진을 붙이고, 100일·N주년 같은 기념일을 달력과 알림으로 미리 챙길 수 있습니다. 10~20대가 다이어리를 꾸미듯 쓰는 디데이 앱을 목표로, 화면의 그림을 모두 펠트 공예 사진 스타일로 만들었습니다.

**완전 무료이고 광고·인앱 결제가 없습니다. 서버·계정이 없고, 디데이와 사진은 기기 안에만 저장합니다.** 앱이 밖으로 보내는 것은 아래뿐입니다.
- 사용자가 [공유]를 눌러 직접 보내는 디데이 링크: 제목·날짜·반복·세는 방식만 담고, 사진·폴더·알림 설정은 담지 않습니다. 내용은 주소의 `#` 뒤에만 있어 링크를 열어도 웹 서버로 전달되지 않습니다.
- 사용자가 처리방침 링크를 누를 때: 기본 브라우저로 웹 페이지를 엽니다. 앱이 보내는 데이터는 없습니다.

자세한 내용은 [개인정보 처리방침](https://zopandagom.github.io/dday-ios/privacy.html)에 있습니다.

**[App Store 에서 무료로 받기](https://apps.apple.com/kr/app/id6842225654)** · iOS 18 이상, iPhone 전용, 한국어·영어.

| | | |
|:---:|:---:|:---:|
| <img src="fastlane/screenshots/ko/01-home.png" width="250" alt="홈: 폴더 칩과 사진 카드로 모은 디데이 목록"> | <img src="fastlane/screenshots/ko/02-detail.png" width="250" alt="디데이 상세: 사귄 지 며칠째인지와 다음 기념일"> | <img src="fastlane/screenshots/ko/03-timeline.png" width="250" alt="기념일 목록: 100일 단위·N주년을 날짜순으로"> |
| <img src="fastlane/screenshots/ko/04-calendar.png" width="250" alt="달력: 이번 달 디데이와 기념일"> | <img src="fastlane/screenshots/ko/05-editor.png" width="250" alt="디데이 편집: 사진·폴더·알림 고르기"> | <img src="fastlane/screenshots/ko/06-widget.png" width="250" alt="홈 화면 위젯: 사진 액자와 달력"> |

<sub>스크린샷은 스크립트(`Tools/Screenshots/capture.sh`)가 시뮬레이터에서 직접 만든 샘플 데이터로 찍고 설명 문구를 얹었습니다. 실제 사용자 데이터는 들어 있지 않습니다.</sub>

## 기능

**사진 카드로 모으는 디데이**
- 디데이마다 내 사진을 붙여 카드 비율(3:2)로 자릅니다. 사진이 없으면 폴더 색 기본 배경을 씁니다. 사진은 고른 것만 받아서 사진 보관함 권한을 묻지 않습니다.
- 목록은 다가오는 날 → 세는 중인 날 → 지난 날 순으로 정렬합니다.
- 디데이 날짜를 생일로 보고 세는 나이·만 나이를 함께 보일 수 있습니다.

**날짜와 세는 방식**
- 양력과 음력(윤달 포함, 한국천문연구원 기준)을 고를 수 있고, 매년 반복할 수 있습니다.
- 남은 날을 세는 D-day 와 지난 날을 세는 D+ 중에 고르고, 시작일(당일)을 1일로 셀지도 고릅니다.

**폴더**
- 생일·가족·연인·친구·기타 기본 폴더에 더해 이름·색(20가지)·아이콘(24가지)을 골라 폴더를 만듭니다.
- 홈 위쪽 폴더 칩으로 거르고, 폴더 관리 화면에서 이름·순서를 바꾸거나 지웁니다.

**기념일 챙기기**
- 디데이 상세에서 다음 기념일("다음 300일 · D-25")을 보고, 기념일 목록에서 디데이 날짜·100일 단위·N주년을 날짜순으로 봅니다. 목록은 열 때마다 오늘로 이동합니다.
- 달력에서 이번 달의 디데이와 기념일을 보고, 날짜를 눌러 그 날 목록을 보거나 바로 디데이를 추가합니다. 음력 날짜도 함께 볼 수 있습니다.

**로컬 알림**
- 기본으로 7일 전·2일 전·당일 오전 9시에 알립니다.
- 디데이 알림·연 단위(N주년) 알림·100일 단위 알림을 디데이마다 켜고 끄고, 범주마다 알림 날짜(30일 전·7일 전·2일 전·당일)를 켜고 끕니다. 알림 시간은 디데이마다 정합니다.
- 알림에는 디데이 사진 썸네일이 붙고, 누르면 그 디데이 상세가 열립니다.

**위젯**
- 홈 화면 작게(사진 액자)·중간, 잠금 화면 원형·직사각형·인라인, 크게(달력)를 지원합니다.
- 폴더나 전체에서 가장 가까운 디데이를 자동으로 보이거나, 디데이를 직접 고릅니다. 달력 위젯은 버튼으로 달을 넘깁니다.

**디데이 공유**
- 상세의 [공유]로 디데이 링크를 보냅니다. 받은 사람에게 앱이 있으면 앱이 열려 내용을 확인한 뒤 [저장]해야 저장됩니다.
- 앱이 없거나 카카오톡 같은 앱 안 브라우저로 열면 웹 페이지가 받은 디데이와 App Store 버튼을 보입니다.

그 밖에 다크 모드, 첫 실행 안내, 손쉬운 사용 '동작 줄이기'에 맞춘 애니메이션을 지원합니다.

## 기술 하이라이트

- **한국 음력 직접 구현.** Foundation 의 `.chinese` 달력은 중국 기준이라 한국 음력과 날짜가 어긋나는 해가 있습니다. 그래서 한국천문연구원 기준 음력 표(1900~2050년, MIT 라이선스 데이터)로 변환기를 만들고, 날짜 차이는 율리우스 일(JDN)로 계산해 시간대에 영향받지 않게 했습니다. 윤달·음력 30일이 없는 해·양력 2월 29일 반복 같은 경계는 Core 모듈의 순수 함수라 단위 테스트로 고정합니다.
- **서버 없는 공유 링크.** 디데이 내용을 주소의 fragment(`#` 뒤)에만 넣어 GitHub Pages 서버에도 전달되지 않게 했습니다. 유니버설 링크로 앱을 열고, 유니버설 링크가 동작하지 않는 앱 안 브라우저에서는 웹 페이지의 버튼이 앱 전용 URL scheme 으로 같은 내용을 넘깁니다. 링크 형식은 버전을 두어 문서로 고정했고, 앱과 웹이 같은 형식으로 읽습니다. 날짜 범위·제목 길이 검사는 앱이 합니다. ([PRODUCT §2 "디데이 공유 링크"](docs/PRODUCT.md#2-확정된-기술-결정))
- **위젯과 저장소 공유.** SwiftData 저장소를 App Group 공간으로 옮겨 앱과 위젯 확장이 함께 씁니다(위젯은 읽기만). 옮길 때는 새 저장소를 검증한 뒤에만 옛 저장소를 지웁니다. 위젯 확장은 앱과 같은 Client Impl 을 조립하는 두 번째 조립 지점이고, 달력 위젯은 AppIntents 버튼으로 앱을 열지 않고 달을 넘깁니다.
- **로컬 알림 예약.** iOS 의 예약 개수 제한 안에서 가까운 순으로 최대 60개를 예약하고, 앱 실행·복귀와 디데이가 바뀔 때 다시 계산합니다. 한 디데이에서 디데이·연 단위·100일 단위 범주가 같은 날 겹치면 우선순위에 따라 하나만 보냅니다. 알림 계획은 Core 순수 로직이라 테스트로 확인합니다.
- **규칙 기반 단방향 MV.** SwiftUI `@Observable` 모델을 View 에 직접 연결하되, 상태는 `private(set)`, View 는 이벤트 메서드만 부릅니다. 프레임워크 없이 규칙과 lint 로 지키고, 외부 의존성은 0개입니다. ([ARCHITECTURE §1](docs/harness/ARCHITECTURE.md#1-실행-흐름))
- **Tuist 모듈러 아키텍처.** Feature 7개 · Client 4개(Interface / Impl / Testing) · Shared 2개로 나눴습니다. SwiftData·UserNotifications·PhotosUI 같은 프레임워크 import 위치와 네트워크 코드 금지는 [SwiftLint 사용자 규칙](.swiftlint.yml)으로 커밋 훅과 CI 에서 검사합니다. Feature 마다 Fake 로 도는 Example 앱이 있습니다.
- **Swift 6 strict concurrency 와 테스트.** 모든 모듈이 Swift 6 언어 모드, `SWIFT_STRICT_CONCURRENCY=complete` 입니다. Swift Testing 으로 쓴 테스트가 약 1,400개이고, 저장 형식은 `VersionedSchema`·마이그레이션 계획과 옛 저장소 열기 테스트로 관리합니다.
- **CI/CD.** PR 마다 GitHub Actions 가 lint·빌드·테스트를 돌리고, Claude 가 규칙 문서 기준으로 리뷰합니다. `vX.Y.Z` 태그를 push 하면 fastlane 이 서명·App Store Connect 업로드·심사 제출을 하고, 머지된 PR 목록과 요약으로 GitHub Release 노트를 씁니다. 스토어 스크린샷(ko·en-US 6장씩)도 스크립트로 찍고 문구를 합성합니다. 처리방침·공유 페이지는 GitHub Pages 로 게시합니다.
- **Claude Code 하네스.** [ios-harness](https://github.com/zopandagom/ios-harness) 템플릿으로 만들었습니다. 검증(`/verify`)·규칙 리뷰(`/arch-review`)·역할별 커밋(`/micro-commit`)·PR(`/pr`) 스킬, 고친 파일을 언급하는 문서를 알려 주는 훅, main 직접 커밋을 막는 git 훅으로 작업 흐름을 고정했습니다. ([CLAUDE.md](CLAUDE.md), [CONVENTIONS §6](docs/harness/CONVENTIONS.md#6-claude-code-작업-방식))

```mermaid
flowchart LR
    App["App<br/>조립 지점"]
    Widget["Widget Extension<br/>두 번째 조립 지점"]
    Feature["Feature<br/>Home · DDayEditor · Calendar · FolderManager<br/>Reminder · Onboarding · Widget"]
    Interface["Client Interface<br/>프로토콜·값 타입"]
    Impl["Client Impl<br/>SwiftData · UserNotifications · PhotosUI · UserDefaults"]
    Testing["Client Testing<br/>Fake"]
    Shared["Shared<br/>Core · DesignSystem"]

    App --> Feature
    App --> Impl
    App -. 임베드 .-> Widget
    Widget --> Feature
    Widget --> Impl
    Feature --> Interface
    Impl --> Interface
    Testing --> Interface
    Feature & Interface & Impl --> Shared
```

<sub>Testing(Fake)은 테스트와 Example 앱만 씁니다. Feature 끼리는 의존하지 않습니다.</sub>

## 직접 빌드하기

```bash
make bootstrap   # 최초 1회: mise 도구(tuist·swiftlint·swiftformat·xcbeautify·Ruby)·fastlane 설치, git 훅 연결
make generate    # Tuist 로 워크스페이스 생성 후 Xcode 로 열기
make test        # 전체 모듈 빌드 + 테스트 + git 훅·출시 스크립트 테스트
make lint        # 포맷·아키텍처 규칙 검사 (make format 으로 자동 수정)
```

화면은 Feature 마다 있는 Example 앱(Fake 데이터)으로 시뮬레이터에서 볼 수 있습니다. 출시·스크린샷 명령은 [CLAUDE.md](CLAUDE.md#이-프로젝트-메모), 태그 출시 규칙은 [PRODUCT §3](docs/PRODUCT.md#3-프로젝트-규칙)에 있습니다. 문의는 [GitHub Issues](https://github.com/zopandagom/dday-ios/issues)로 받습니다.

## 문서
- [제품 결정](docs/PRODUCT.md): 제품 약속, 확정된 기술 결정, 프로젝트 규칙
- [개발 계획](docs/DEVELOPMENT_PLAN.md): MVP, 로드맵, 출시 준비, 위험
- [아키텍처](docs/harness/ARCHITECTURE.md): 단방향 MV, 모듈 구조
- [개발 규칙](docs/harness/CONVENTIONS.md): 해야 할 것 / 하지 말아야 할 것 (코드·테스트·git·리뷰)
- [작업 진행 방식](docs/harness/WORKFLOW.md): 작업 흐름과 완료 기준
- [디자인 에셋](docs/DESIGN_ASSETS.md): 펠트 공예 이미지 목록과 프롬프트
- [Claude Code 작업 안내](CLAUDE.md)
