#!/bin/bash
# check-store-metadata.sh 가 한도를 넘거나 빠진 스토어 메타데이터를 실패로 보는지 확인한다 (네트워크 없음).
# make test-release-tag 가 실행하고, make test(로컬·CI)가 그것을 포함한다.
# 사용: test-check-store-metadata.sh [검사 스크립트]   (기본: 이 스크립트 옆의 check-store-metadata.sh)
#   0 레포의 실제 메타데이터 통과, 1 정상 세트 통과, 2 한글 30자 이름 통과(바이트가 아니라 글자), 3 31자 이름 실패,
#   4 171자 홍보 문구 실패, 5 4001자 설명 실패, 6 4001자 릴리스 노트 실패, 7 키워드 한글 33자(99바이트) 통과,
#   7b 키워드 100바이트 통과, 8 키워드 101바이트 실패, 9 빈 키워드 항목 실패, 10 필수 파일 없음 실패, 11 처리방침 주소가 앱과 다르면 실패,
#   12 http:// 주소 실패, 13 언어 폴더가 빠지면 실패, 14 모르는 언어 폴더 실패, 15 review_information 폴더는 언어가 아님,
#   16 copyright 없음 실패, 17 카테고리 id 형식이 아니면 실패, 18 앱 처리방침 주소를 못 찾으면 실패, 19 폴더 없음 실패
# 출력 문구를 비교하므로 check-store-metadata.sh 의 형식을 바꾸면 여기도 고친다.
set -euo pipefail

check="${1:-$(dirname "${BASH_SOURCE[0]}")/check-store-metadata.sh}"
check="$(cd "$(dirname "$check")" && pwd)/$(basename "$check")"
[[ -x "$check" ]] || { echo "검사 스크립트를 실행할 수 없습니다: $check" >&2; exit 1; }

tmp=$(mktemp -d "${TMPDIR:-/tmp}/dday-store-metadata.XXXXXX")
trap 'rm -rf "$tmp"' EXIT

failures=0
ok() { echo "ok   $1"; }
fail() {
  echo "FAIL $1: $2"
  [[ -z ${3:-} ]] || sed -n '1,12s/^/       /p' <<<"$3"
  failures=$((failures + 1))
}

privacy="https://example.invalid/privacy.html"
links="$tmp/AppInfoLinks.swift"
printf '  static let privacyPolicy = URL(string: "%s")!\n' "$privacy" >"$links"

# repeat <글자> <개수>
repeat() {
  local out="" i
  for ((i = 0; i < $2; i++)); do out+="$1"; done
  printf '%s' "$out"
}

# metadata <폴더>: 통과하는 최소 세트를 새로 만든다. 이어서 set_file 로 바꾼다.
metadata() {
  local dir="$1" language
  rm -rf "$dir"
  mkdir -p "$dir"
  printf '%s\n' "2026 Example" >"$dir/copyright.txt"
  printf '%s\n' "LIFESTYLE" >"$dir/primary_category.txt"
  for language in ko en-US; do
    mkdir -p "$dir/$language"
    printf '%s\n' "이름" >"$dir/$language/name.txt"
    printf '%s\n' "부제" >"$dir/$language/subtitle.txt"
    printf '%s\n' "기념일,커플" >"$dir/$language/keywords.txt"
    printf '%s\n' "홍보 문구" >"$dir/$language/promotional_text.txt"
    printf '%s\n\n%s\n' "설명 첫 줄" "설명 둘째 줄" >"$dir/$language/description.txt"
    printf '%s\n' "https://example.invalid/support.html" >"$dir/$language/support_url.txt"
    printf '%s\n' "$privacy" >"$dir/$language/privacy_url.txt"
  done
}

# set_file <폴더> <상대 경로> <내용>
set_file() {
  mkdir -p "$(dirname "$1/$2")"
  printf '%s\n' "$3" >"$1/$2"
}

# run <이름> <기대 종료(pass|fail)> <출력에 있어야 할 문구> [검사 인자…]
run() {
  local name="$1" want="$2" needle="$3" s
  shift 3
  "$check" "$@" >"$tmp/out" 2>"$tmp/err" && s=0 || s=$?
  if [[ "$want" == pass ]]; then
    if ((s != 0)); then
      fail "$name" "통과해야 하는데 실패했습니다 (종료 $s)" "$(<"$tmp/err")"
    elif ! grep -qF "$needle" "$tmp/out"; then
      fail "$name" "출력에 '$needle' 가 없습니다" "$(<"$tmp/out")"
    else
      ok "$name"
    fi
  else
    if ((s == 0)); then
      fail "$name" "실패해야 하는데 통과했습니다" "$(<"$tmp/out")"
    elif ! grep -qF "$needle" "$tmp/err"; then
      fail "$name" "오류에 '$needle' 가 없습니다" "$(<"$tmp/err")"
    else
      ok "$name"
    fi
  fi
}

run "0 레포의 실제 메타데이터 통과" pass "OK 스토어 메타데이터 언어 2개 (ko en-US)"

dir="$tmp/metadata"
metadata "$dir"
run "1 정상 세트 통과" pass "OK 스토어 메타데이터 언어 2개" "$dir" "$links"

metadata "$dir"
set_file "$dir" ko/name.txt "$(repeat 가 30)"
run "2 한글 30자 이름은 통과 (글자로 센다)" pass "OK 스토어 메타데이터" "$dir" "$links"

metadata "$dir"
set_file "$dir" ko/name.txt "$(repeat 가 31)"
run "3 31자 이름은 실패" fail "ko/name.txt 가 31자로 한도 30자를 넘습니다" "$dir" "$links"

metadata "$dir"
set_file "$dir" en-US/promotional_text.txt "$(repeat a 171)"
run "4 171자 홍보 문구는 실패" fail "en-US/promotional_text.txt 가 171자로 한도 170자를 넘습니다" "$dir" "$links"

metadata "$dir"
set_file "$dir" ko/description.txt "$(repeat 가 4001)"
run "5 4001자 설명은 실패" fail "ko/description.txt 가 4001자로 한도 4000자를 넘습니다" "$dir" "$links"

metadata "$dir"
set_file "$dir" en-US/release_notes.txt "$(repeat a 4001)"
run "6 4001자 릴리스 노트는 실패" fail "en-US/release_notes.txt 가 4001자로 한도 4000자를 넘습니다" "$dir" "$links"

metadata "$dir"
set_file "$dir" ko/keywords.txt "$(repeat 가 33)"
run "7 키워드 한글 33자(99바이트)는 통과" pass "OK 스토어 메타데이터" "$dir" "$links"

metadata "$dir"
set_file "$dir" ko/keywords.txt "$(repeat 가 33)a"
run "7b 키워드 100바이트는 통과 (경계)" pass "OK 스토어 메타데이터" "$dir" "$links"

metadata "$dir"
set_file "$dir" ko/keywords.txt "$(repeat 가 33)ab"
run "8 키워드 101바이트는 실패" fail "ko/keywords.txt 가 101바이트로 한도 100바이트(UTF-8)를 넘습니다" "$dir" "$links"

metadata "$dir"
set_file "$dir" en-US/keywords.txt "countdown,,birthday"
run "9a 겹친 쉼표는 실패" fail "en-US/keywords.txt 에 빈 항목이 있습니다" "$dir" "$links"
set_file "$dir" en-US/keywords.txt "countdown,birthday,"
run "9b 끝 쉼표는 실패" fail "en-US/keywords.txt 에 빈 항목이 있습니다" "$dir" "$links"

metadata "$dir"
rm "$dir/ko/subtitle.txt"
set_file "$dir" en-US/description.txt "   "
run "10a 필수 파일 없음은 실패" fail "ko/subtitle.txt 가 없거나 비어 있습니다" "$dir" "$links"
run "10b 공백뿐인 필수 파일도 실패" fail "en-US/description.txt 가 없거나 비어 있습니다" "$dir" "$links"

metadata "$dir"
set_file "$dir" en-US/privacy_url.txt "https://example.invalid/other.html"
run "11 처리방침 주소가 앱과 다르면 실패" fail "en-US/privacy_url.txt 가 앱의 처리방침 주소와 다릅니다: https://example.invalid/other.html" "$dir" "$links"

metadata "$dir"
set_file "$dir" ko/support_url.txt "http://example.invalid/support.html"
run "12 http:// 주소는 실패" fail "ko/support_url.txt 는 https:// 로 시작해야 합니다" "$dir" "$links"

metadata "$dir"
rm -rf "$dir/en-US"
run "13 언어 폴더가 빠지면 실패" fail "언어 폴더가 en-US ko 와 다릅니다 (지금: ko)" "$dir" "$links"

metadata "$dir"
cp -R "$dir/ko" "$dir/ja"
run "14 모르는 언어 폴더는 실패" fail "언어 폴더가 en-US ko 와 다릅니다 (지금: en-US ja ko)" "$dir" "$links"

metadata "$dir"
set_file "$dir" review_information/notes.txt "심사 메모"
run "15 review_information 은 언어 폴더가 아님" pass "OK 스토어 메타데이터" "$dir" "$links"

metadata "$dir"
rm "$dir/copyright.txt"
run "16 copyright 없음은 실패" fail "copyright.txt 가 없거나 비어 있습니다" "$dir" "$links"

metadata "$dir"
set_file "$dir" primary_category.txt "Lifestyle"
run "17 카테고리 id 형식이 아니면 실패" fail "primary_category.txt 는 ASC 카테고리 id(예: LIFESTYLE)여야 합니다: Lifestyle" "$dir" "$links"

metadata "$dir"
printf '%s\n' "enum AppInfoLinks {}" >"$tmp/EmptyLinks.swift"
run "18 앱 처리방침 주소를 못 찾으면 실패" fail "앱의 처리방침 주소(AppInfoLinks.privacyPolicy)를 찾지 못했습니다" "$dir" "$tmp/EmptyLinks.swift"

run "19 폴더가 없으면 실패" fail "메타데이터 폴더가 없습니다" "$tmp/none" "$links"

if ((failures > 0)); then
  echo "FAIL 스토어 메타데이터 검사 테스트 ${failures}개"
  exit 1
fi
echo "OK 스토어 메타데이터 검사 테스트"
