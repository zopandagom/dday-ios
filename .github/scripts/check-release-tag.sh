#!/bin/bash
# 출시 태그 검사 (docs/PRODUCT.md §3 "태그 출시").
# 부르는 곳: .github/workflows/release.yml check 잡, fastlane/Fastfile 의 release_version.
# 테스트: make test-release-tag (.github/scripts/test-check-release-tag.sh, make test·CI 포함).
# 문구는 테스트가 확인하므로 바꾸면 테스트도 고친다.
#
# 사용:
#   check-release-tag.sh version <tag>
#     태그가 vX.Y.Z(각 자리는 앞자리 0 없는 정수)면 v 를 뗀 X.Y.Z 를 stdout 에 쓰고 0.
#     App Store 의 CFBundleShortVersionString 은 점으로 나눈 정수 셋까지라 접미사(-rc.1)·네 자리도 거절한다.
#     같은 정규식이 release-notes.sh 의 tag_pattern 에 복제돼 있다. 형식을 바꾸면 함께 고친다.
#   check-release-tag.sh on-main <sha> <main-ref>
#     커밋(annotated 태그 객체면 그 커밋)이 main-ref 의 first-parent 사슬(main 에 직접 쌓인 커밋: 머지 커밋·초기 커밋)에 있으면 0.
#     조상이기만 한 커밋(Merge commit 으로 머지된 기능 브랜치 커밋)은 거절한다. PR 머지 직후 기능 브랜치에 남은 채
#     태그를 달면 그사이 main 에 들어온 PR 이 빠진 빌드가 심사에 제출되기 때문이다.
#     얕은 체크아웃·main-ref 없음은 판정할 수 없으므로 통과가 아니라 실패로 본다.
set -euo pipefail

die() {
  echo "$1" >&2
  exit 1
}

cmd="${1:-}"
case "$cmd" in
  version)
    (($# == 2)) || die "사용: $0 version <tag>"
    tag="$2"
    if [[ "$tag" =~ ^v((0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*))$ ]]; then
      echo "${BASH_REMATCH[1]}"
    else
      die "출시 태그는 vX.Y.Z 형식이어야 합니다: $tag"
    fi
    ;;
  on-main)
    (($# == 3)) || die "사용: $0 on-main <sha> <main-ref>"
    sha="$2"
    main_ref="$3"
    [[ $(git rev-parse --is-shallow-repository) == false ]] ||
      die "얕은 체크아웃이라 태그 커밋이 main 에 있는지 판정할 수 없습니다(fetch-depth: 0 필요)."
    main_commit=$(git rev-parse --verify -q "$main_ref^{commit}") ||
      die "main ref 를 찾을 수 없습니다: $main_ref"
    commit=$(git rev-parse --verify -q "$sha^{commit}") ||
      die "커밋을 찾을 수 없습니다: $sha"
    # 파이프로 grep -q 에 넘기면 rev-list 가 SIGPIPE 로 끝나 pipefail 에서 실패로 보일 수 있어 먼저 받아 둔다.
    first_parents=$(git rev-list --first-parent "$main_commit") ||
      die "git rev-list 가 실패했습니다: $main_ref"
    if grep -qxF "$commit" <<<"$first_parents"; then
      echo "태그 커밋 $commit 이 $main_ref 에 있습니다."
      exit 0
    fi
    git merge-base --is-ancestor "$commit" "$main_commit" && s=0 || s=$?
    case "$s" in
      0) die "태그 커밋이 main 의 머지 커밋이 아닙니다(머지된 기능 브랜치 커밋에 태그? main 을 받은 뒤 main 끝에 태그): $commit" ;;
      1) die "태그 커밋이 main 에 없습니다(기능 브랜치 커밋에 태그?): $commit" ;;
      *) die "git merge-base 가 실패했습니다(종료 $s): $commit $main_ref" ;;
    esac
    ;;
  *)
    die "사용: $0 version <tag> | on-main <sha> <main-ref>"
    ;;
esac
