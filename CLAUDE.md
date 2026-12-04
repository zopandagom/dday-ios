# 디데이

10~20대 여성을 위한 예쁜 디데이 앱. 디데이를 폴더로 묶어 보고, 사진을 붙이고, 로컬 알림(기본 7일 전·2일 전·당일 오전 9시)을 받는다. 양력·음력(한국천문연구원 기준)을 지원하고 한국어·영어로 제공한다.
**핵심 약속: 완전 무료·광고 없음. 서버·로그인 없이 모든 데이터(디데이·사진)는 기기 안에만 저장하고 밖으로 보내지 않는다** (예외: 사용자가 직접 보내는 디데이 공유 링크, 사진 없음. `docs/PRODUCT.md` §1).

## 하네스
아래 줄이 하네스 안내(`docs/harness/GUIDE.md`: 문서 목록·명령·작업 흐름·반드시 지킬 것)를 불러온다. `docs/harness/` 는 하네스 소유라 고치지 않는다.

@docs/harness/GUIDE.md

## 이 프로젝트 메모
이 프로젝트에서 Claude 가 알아야 할 것(자주 쓰는 명령, 주의할 외부 시스템 등)을 적는다. 규칙은 `docs/PRODUCT.md` §3 에 쓴다.

출시 명령 (흐름·결정: `docs/PRODUCT.md` §2 "출시", 규칙: §3 "태그 출시"):
| 명령 | 용도 |
|---|---|
| `make bootstrap` | 하네스 명령 표의 내용에 더해 Ruby(`.mise.toml`)와 fastlane(`bundle install`)을 설치한다. `.mise.toml`·`Gemfile` 이 바뀐 뒤에도 다시 돌린다 |
| `make test-release-tag` | 출시 스크립트 테스트(`.github/scripts/test-*.sh`: 태그 검사·Release 노트 PR 목록·스토어 URL·스크린샷 세트·메타데이터 글자 수(레포의 실제 메타데이터 포함)·스크린샷 문구 파일 형식). `make test` 가 포함 |
| `make lanes` | fastlane lane 목록 (`Gemfile`·`Fastfile`·`Appfile` 이 읽히는지 확인). `fastlane/`·`Gemfile*` 을 고쳤으면 PR 전에 돌린다 (`/pr` 의 검사가 보지 않는다) |
| 출시 | **사용자가 지시할 때만.** main 을 받은 뒤 main 의 머지 커밋에 `vX.Y.Z` 태그 push → `release.yml` 이 `make release` 로 업로드·심사 제출하고 GitHub Release 노트(AI 요약 + PR 목록)를 게시. 리허설은 `gh workflow run Release --ref main -f version=X.Y.Z -f submit=false` |
| `Tools/Screenshots/capture.sh [언어…]` | 스토어 스크린샷 ko·en-US 6장씩을 다시 찍고 설명 문구(`Tools/Screenshots/captions/<언어>.tsv`)를 얹어 `fastlane/screenshots/` 를 바꾼다(DEBUG 촬영 모드, 약 4분). 문구만 고쳤으면 `Tools/Screenshots/compose.sh` (몇 초). **전용 시뮬레이터 "DDay Screenshots iPhone 17 Pro Max" 를 매번 지운다.** 화면이 바뀐 태그 전 PR 에서 돌리고 12장을 눈으로 확인한다 (PRODUCT §2 "스토어 문구·스크린샷") |
| `make release-ipa` | archive + export 만 (`RELEASE_VERSION=1.0.0 RELEASE_BUILD_NUMBER=1`). 서명 확인·문제 재현용 |

- 레포가 공개라 Actions 로그·아티팩트도 공개다. 출시 워크플로에 `set -x`·키 출력·ipa/dSYM 아티팩트를 넣지 않는다.
- `fastlane/Appfile` 의 번들 ID 는 `Env.bundleIdPrefix` 의 복제다. 바꾸면 함께 고친다. 위젯 확장 번들 ID(`Env.widgetBundleID` = `com.zopandagom.dday.widget`)와 App Group ID(`Env.appGroupID` = `group.<번들 ID 접두사>`, Tuist 가 앱·위젯 entitlement 와 Info.plist 키 `DDayAppGroupIdentifier` 를 함께 만들고 DDayStore Impl 이 그 키 이름을 상수로 복제)도 접두사를 따르므로, 바꾸면 developer.apple.com 의 App Group·App ID 등록과 연결도 다시 한다 (`docs/PRODUCT.md` §2 "출시"). 출시 뒤 App Group 을 바꾸면 이전 코드는 앱 컨테이너의 옛 위치만 보므로 옛 그룹의 저장소를 옮기지 않아 기존 데이터가 앱에 보이지 않게 된다 (바꾸려면 그룹 간 이전을 먼저 설계한다). 공유 링크 연결 파일(AASA, 별도 레포 `zopandagom/zopandagom.github.io` 의 `.well-known/apple-app-site-association`)도 팀 ID·번들 ID 를 복제하므로 함께 고친다 (`docs/PRODUCT.md` §2 "디데이 공유 링크").
