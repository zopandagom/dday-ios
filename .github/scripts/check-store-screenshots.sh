#!/bin/bash
# 스토어 스크린샷 세트 검사 (docs/PRODUCT.md §3 "태그 출시").
# 부르는 곳: fastlane/Fastfile 의 release lane(fastlane/screenshots 가 있을 때, ASC 조회·빌드 전),
#   Tools/Screenshots/compose.sh(capture.sh 가 부른다. 합성한 세트를 바꾼 뒤 마지막 단계).
# 테스트: make test-release-tag (.github/scripts/test-check-store-screenshots.sh, make test·CI 포함).
# 문구는 테스트가 확인하므로 바꾸면 테스트도 고친다.
#
# 사용: check-store-screenshots.sh <스크린샷 폴더>
#   폴더 바로 아래의 언어 폴더(ko, en-US …)마다 PNG 가 1~10장이고, 모든 언어 폴더의 파일 이름 목록이 같고,
#   모든 장이 6.9인치 세로 1320×2868 이고 알파가 없으면 통과. 아니면 틀린 것을 모두 알리고 1.
#   업로드가 덮어쓰기(언어별 ASC 스크린샷 전부를 레포 세트로 바꿈)라, 불완전한 세트로 바꾸지 않게 빌드 전에 막는다.
#   PNG 가 아닌 파일(.DS_Store 제외)이 있어도 실패로 본다(deliver 가 jpg 도 올려 세트가 섞인다).
# 환경 변수 SIPS: 쓸 sips (기본 sips, macOS 전용).
set -euo pipefail

width=1320
height=2868
max_count=10 # App Store 의 기기 크기당 최대 장 수

dir="${1:-}"
[[ -n "$dir" ]] || { echo "사용: $0 <스크린샷 폴더>" >&2; exit 1; }
[[ -d "$dir" ]] || { echo "FAIL 스토어 스크린샷: 폴더가 없습니다: $dir" >&2; exit 1; }
sips="${SIPS:-sips}"

shopt -s nullglob
languages=()
for path in "$dir"/*/; do
  languages+=("$(basename "$path")")
done
((${#languages[@]} > 0)) || { echo "FAIL 스토어 스크린샷: 언어 폴더가 없습니다: $dir" >&2; exit 1; }

failures=0
fail() {
  echo "FAIL 스토어 스크린샷: $1" >&2
  failures=$((failures + 1))
}

reference_names=""
reference_language=""
for language in "${languages[@]}"; do
  names=()
  for file in "$dir/$language"/*; do
    name=$(basename "$file")
    [[ "$name" == .DS_Store ]] && continue
    if [[ ! -f "$file" || "$name" != *.png ]]; then
      fail "$language/$name 는 PNG 파일이 아닙니다"
      continue
    fi
    names+=("$name")
    info=$("$sips" -g pixelWidth -g pixelHeight -g hasAlpha "$file" 2>/dev/null) || {
      fail "$language/$name 를 읽지 못했습니다"
      continue
    }
    w=$(awk '/pixelWidth:/ {print $2}' <<<"$info")
    h=$(awk '/pixelHeight:/ {print $2}' <<<"$info")
    alpha=$(awk '/hasAlpha:/ {print $2}' <<<"$info")
    [[ "$w" == "$width" && "$h" == "$height" ]] || fail "$language/$name 크기 ${w:-?}×${h:-?} (필요: ${width}×${height})"
    [[ "$alpha" == no ]] || fail "$language/$name 에 알파가 있습니다"
  done
  count=${#names[@]}
  if ((count == 0 || count > max_count)); then
    fail "$language 는 PNG 가 ${count}장입니다 (필요: 1~${max_count}장)"
  fi
  joined=$( ((count > 0)) && printf '%s\n' "${names[@]}" | LC_ALL=C sort | paste -sd ' ' - || true)
  if [[ -z "$reference_language" ]]; then
    reference_language="$language"
    reference_names="$joined"
  elif [[ "$joined" != "$reference_names" ]]; then
    fail "$language 의 파일 목록이 $reference_language 와 다릅니다 ($joined / $reference_names)"
  fi
done

((failures == 0)) || exit 1
echo "OK 스토어 스크린샷: ${languages[*]} 각 $(wc -w <<<"$reference_names" | tr -d ' ')장"
