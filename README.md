# 디데이

10~20대 여성을 위한 예쁜 디데이 앱이다. 디데이를 생일·가족·연인 같은 폴더로 묶어 보고, 디데이마다 사진을 붙이고, 30일 전·7일 전·2일 전·당일 중 고른 날짜에 로컬 알림을 받는다. 한국어·영어를 지원한다.

**핵심 약속: 완전 무료·광고 없음. 서버·로그인 없이 모든 데이터(디데이·사진)는 기기 안에만 저장한다. 밖으로 나가는 것은 사용자가 직접 공유한 디데이 링크(사진 없음)뿐이다.**

## 핵심 기능 (MVP)
- 디데이 추가·수정·삭제·목록 (다가오는 → 세는 중 → 지난 순 정렬, 상세는 docs/DEVELOPMENT_PLAN.md)
- 나이 표시: 디데이 날짜를 생일로 보고 목록 카드·상세에 세는 나이·만 나이 (디데이마다 켜기·끄기)
- 양력·음력(윤달 포함, 한국천문연구원 기준) 날짜, 매년 반복, 세는 방식(D-day(디데이 당일을 1일로 세기 옵션) / D+(시작일을 1일로 세기 옵션))
- 디데이마다 이미지 (내 사진 또는 기본 배경, 카드 비율 자르기)
- 폴더: 기본 폴더(생일·가족·연인·친구·기타) + 직접 만든 폴더
- 달력으로 보기: 월 달력에 디데이와 켜 둔 기념일(N주년·100일 단위), 날짜를 누르면 그 날 목록, 폴더 필터, 고른 날짜에서 바로 디데이 추가, 음력 날짜 표시, 연월 바로 이동
- 디데이 상세에서 다음 기념일을 보고, 기념일 목록(디데이 날짜·100일 단위·N주년을 날짜 순으로, 100일 단위·연 단위는 체크로 거르기)을 열면 오늘로 바로 이동
- 로컬 알림: 기본 7일 전·2일 전·당일 오전 9시, 디데이마다 끄기·시간 설정, 디데이 알림·연 단위(N주년) 알림·100일 단위(100·200·300…일) 알림을 디데이마다 켜고 끄고 범주마다 알림 날짜(30일 전·7일 전·2일 전·당일) 켜기·끄기, 알림에 디데이 사진 썸네일 첨부, 알림을 누르면 그 디데이 상세
- 디데이 공유: 상세 [공유] 로 디데이 링크(제목·날짜·반복·세는 방식, 사진 없음)를 보내고, 받은 링크는 내용을 확인한 뒤 [저장] 해야 저장 (앱이 없으면 웹 미리보기와 App Store 안내)
- 위젯: 홈 화면 작게(사진 액자)·중간, 잠금 화면 원형·직사각형·인라인, 크게(달력, 버튼으로 달 넘기기). 자동(폴더 또는 전체에서 가장 가까운 디데이) 또는 직접 고른 디데이, 누르면 그 디데이 상세·달력의 그 날 (잠금 화면에서도 가리지 않음)
- 한국어·영어, 다크 모드, 첫 실행 안내, 앱 정보(약속·개인정보 처리방침·오픈소스 라이선스)

## 기술 스택
- SwiftUI (규칙 기반 단방향 MV), Swift 6 strict concurrency, iOS 18.0+ (iPhone)
- Tuist 모듈러 아키텍처 (Feature / Client Interface·Impl·Testing / Shared)
- SwiftData (디데이·폴더·이미지 저장, 앱과 위젯이 함께 쓰는 App Group 공간), WidgetKit·AppIntents (위젯·위젯 설정), UserNotifications (로컬 알림), UserDefaults (첫 실행 안내 표시·달력 음력 보기·달력 위젯이 넘겨 둔 달), PhotosUI (사진 선택), String Catalog (ko/en). BackgroundTasks(알림 재예약 보조)는 후속

## 시작하기
```bash
make bootstrap   # mise 로 tuist·swiftlint·swiftformat·xcbeautify·Ruby 설치, fastlane(bundle install) 설치, git 훅(pre-commit: main 커밋 차단·lint, pre-merge-commit: main 머지 커밋 차단, pre-push: main push 차단) 연결
make generate    # DDay.xcworkspace 생성 후 Xcode 로 열기
make test        # 전체 모듈 빌드 + 테스트 + git 훅 테스트 + 출시 스크립트 테스트
make test-hooks  # git 훅 동작 테스트만 (임시 레포에서 main 커밋·머지 커밋·push 차단과 기능 브랜치 통과 확인)
make lint        # 포맷·아키텍처 규칙 검사 (make format 으로 자동 수정)
```

`vX.Y.Z` 태그를 main 의 머지 커밋에 push 하면 GitHub Actions(`release.yml`)가 fastlane 으로 서명·App Store Connect 업로드·심사 제출까지 하고, 통과하면 자동 공개한다. GitHub Release 노트도 함께 게시한다 ([PRODUCT §3 태그 출시](docs/PRODUCT.md#3-프로젝트-규칙)). 스토어 문구는 `fastlane/metadata/`(ko·en-US), 스크린샷은 `Tools/Screenshots/capture.sh` 가 시뮬레이터에서 샘플 데이터로 찍어 설명 문구를 얹은 `fastlane/screenshots/` 다.

개인정보 처리방침·지원 페이지(와 앱이 없는 사람이 공유 링크를 열 때 보는 `share/`)는 `site/` 에 있고, main 에 머지되면 GitHub Actions(`pages.yml`)가 [GitHub Pages](https://zopandagom.github.io/dday-ios/) 로 게시한다. 앱 정보 화면의 처리방침 링크와 스토어 URL 이 이 주소를 가리킨다 ([PRODUCT §2](docs/PRODUCT.md#2-확정된-기술-결정)). 문의는 [GitHub Issues](https://github.com/zopandagom/dday-ios/issues).

## 문서
- [제품 결정: 약속·기술 결정·프로젝트 규칙](docs/PRODUCT.md)
- [아키텍처](docs/harness/ARCHITECTURE.md)
- [개발 규칙: 해야 할 것 / 하지 말아야 할 것](docs/harness/CONVENTIONS.md)
- [개발 계획과 로드맵](docs/DEVELOPMENT_PLAN.md)
- [작업 진행 방식과 완료 기준](docs/harness/WORKFLOW.md)
- [Claude Code 작업 안내](CLAUDE.md)

이 프로젝트는 [ios-harness](https://github.com/zopandagom/ios-harness) 템플릿으로 만들었다 (`.harness-version`). 하네스 변경은 플러그인을 업데이트한 뒤 `/ios-harness:update-harness` 로 가져온다.
