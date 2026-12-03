#!/bin/bash
# 스토어 스크린샷 문구 파일(Tools/Screenshots/captions/<언어>.tsv)이 합성에 쓸 수 있는 형식인지 확인한다 (네트워크 없음).
# make test-release-tag 가 실행하고, make test(로컬·CI)가 그것을 포함한다.
#   - 언어마다(ko·en-US, check-store-metadata.sh 의 LANGUAGES 와 같다) 파일이 있고, 줄마다 `<줄기>\t<첫 줄>\t<둘째 줄>` (빈 칸 없음)
#   - 언어마다 줄기 목록·순서가 같고, Tools/Screenshots/capture.sh 의 scenes 파일 이름 목록과 같다
# 글자가 그림 폭에 들어가는지는 합성(compose.swift)이 글자 크기를 줄여 보고, 넘치면 compose.sh 가 실패한다.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
captions_dir="$root/Tools/Screenshots/captions"
capture="$root/Tools/Screenshots/capture.sh"
languages=(ko en-US)

failures=0
fail() {
  echo "FAIL 스크린샷 문구: $1"
  failures=$((failures + 1))
}

# capture.sh 의 scenes=(01-home:home …) 에서 파일 이름만.
scene_line="$(grep -m 1 '^scenes=(' "$capture" || true)"
[[ -n "$scene_line" ]] || { echo "FAIL 스크린샷 문구: capture.sh 에서 scenes 목록을 찾지 못했습니다"; exit 1; }
expected="$(sed -e 's/^scenes=(//' -e 's/)$//' <<<"$scene_line" | tr ' ' '\n' | cut -d: -f1)"

for language in "${languages[@]}"; do
  file="$captions_dir/$language.tsv"
  if [[ ! -f "$file" ]]; then
    fail "$language.tsv 가 없습니다"
    continue
  fi
  body="$(grep -v -e '^#' -e '^[[:space:]]*$' "$file" || true)"
  while IFS= read -r line; do
    [[ -n "$line" ]] || continue
    IFS=$'\t' read -r -a columns <<<"$line"
    if ((${#columns[@]} != 3)) || [[ -z "${columns[0]}" || -z "${columns[1]}" || -z "${columns[2]}" ]]; then
      fail "$language.tsv 줄 형식이 틀립니다(줄기\\t첫 줄\\t둘째 줄): $line"
    fi
  done <<<"$body"
  stems="$(cut -f1 <<<"$body")"
  [[ "$stems" == "$expected" ]] ||
    fail "$language.tsv 줄기 목록이 capture.sh 장면($(tr '\n' ' ' <<<"$expected"))과 다릅니다: $(tr '\n' ' ' <<<"$stems")"
done

if ((failures > 0)); then
  echo "FAIL 스크린샷 문구 검사 ${failures}개"
  exit 1
fi
echo "OK 스크린샷 문구 ${#languages[@]}개 언어"
