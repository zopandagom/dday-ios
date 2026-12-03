#!/bin/bash
# 스토어 메타데이터 검사: 필요한 파일·App Store 글자 수 한도·URL 형식·처리방침 주소 (docs/PRODUCT.md §3 "태그 출시").
# 부르는 곳: fastlane/Fastfile 의 release lane(fastlane/metadata 가 있을 때, ASC 조회·빌드 전).
# 테스트: make test-release-tag (.github/scripts/test-check-store-metadata.sh, 레포의 실제 메타데이터 포함. make test·CI 포함).
# 문구는 테스트가 확인하므로 바꾸면 테스트도 고친다.
#
# 사용: check-store-metadata.sh [메타데이터 폴더] [AppInfoLinks.swift]
#   (기본: 레포의 fastlane/metadata, Projects/Features/Home/Sources/AppInfoLinks.swift)
#   - 루트: copyright.txt·primary_category.txt 가 비어 있지 않고, primary_category 는 ASC 카테고리 id 형식(LIFESTYLE 등 대문자·_).
#   - 언어 폴더는 정확히 LANGUAGES(앱이 지원하는 언어). deliver 가 언어로 보지 않는 폴더(review_information 등)는 뺀다.
#   - 언어마다 REQUIRED 파일이 있고 비어 있지 않음.
#   - 글자 수(앞뒤 공백을 뺀 값, 줄바꿈 포함): name·subtitle ≤ 30, promotional_text ≤ 170, description·release_notes(있으면) ≤ 4000.
#   - keywords: UTF-8 ≤ 100 바이트(ASC 의 한도 단위가 확인되지 않아 보수적으로 바이트), 쉼표로 나눈 항목에 빈 항목 없음.
#   - *_url.txt 는 비어 있지 않으면 https:// 로 시작. privacy_url.txt 는 앱 정보 시트의 처리방침 링크(AppInfoLinks.privacyPolicy)와 같음.
#   틀린 것을 모두 알리고 1. ASC 에 올리다 한도에 걸려 중간에 멈추는 것을 빌드 전에 막는다.
#   주소가 실제로 열리는지는 check-store-urls.sh 가 본다(release.yml check 잡).
set -euo pipefail

# 글자 수를 바이트가 아니라 글자로 센다 (C.UTF-8 은 macOS·Ubuntu 에 모두 있다).
export LC_ALL=C.UTF-8

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
metadata="${1:-$root/fastlane/metadata}"
links="${2:-$root/Projects/Features/Home/Sources/AppInfoLinks.swift}"

# 앱이 지원하는 언어(String Catalog ko·en). 언어를 늘리면 여기와 fastlane/screenshots 를 함께 고친다.
LANGUAGES=(ko en-US)
REQUIRED=(name subtitle keywords promotional_text description support_url privacy_url)
# deliver 가 언어 폴더로 보지 않는 이름 (Deliver::Loader 의 EXCEPTION_DIRECTORIES·SPECIAL_DIR_NAMES).
NOT_LANGUAGES=" review_information trade_representative_contact_information app_clip_review_information default appleTV iMessage "
KEYWORDS_BYTE_LIMIT=100

failures=0
fail() {
  echo "FAIL 스토어 메타데이터: $1" >&2
  failures=$((failures + 1))
}

# 파일 내용의 앞뒤 공백을 뺀 값 (deliver 도 앞뒤 공백을 지우고 올린다).
value() {
  local text
  text="$(<"$1")"
  text="${text#"${text%%[![:space:]]*}"}"
  printf '%s' "${text%"${text##*[![:space:]]}"}"
}

[[ -d "$metadata" ]] || { echo "FAIL 스토어 메타데이터: 메타데이터 폴더가 없습니다: $metadata" >&2; exit 1; }

# 앱의 처리방침 주소 (static let privacyPolicy = URL(string: "…")!).
privacy_policy=""
if [[ -f "$links" ]]; then
  privacy_policy="$(sed -n 's/.*static let privacyPolicy = URL(string: "\([^"]*\)").*/\1/p' "$links" | head -n 1)"
fi
[[ -n "$privacy_policy" ]] || fail "앱의 처리방침 주소(AppInfoLinks.privacyPolicy)를 찾지 못했습니다: $links"

for key in copyright primary_category; do
  path="$metadata/$key.txt"
  if [[ ! -f "$path" || -z "$(value "$path")" ]]; then
    fail "$key.txt 가 없거나 비어 있습니다"
  fi
done
if [[ -f "$metadata/primary_category.txt" ]]; then
  category="$(value "$metadata/primary_category.txt")"
  [[ -z "$category" || "$category" =~ ^[A-Z][A-Z_]*$ ]] ||
    fail "primary_category.txt 는 ASC 카테고리 id(예: LIFESTYLE)여야 합니다: $category"
fi

shopt -s nullglob
found=()
for path in "$metadata"/*/; do
  name="$(basename "$path")"
  [[ "$NOT_LANGUAGES" == *" $name "* ]] || found+=("$name")
done
expected="$(printf '%s\n' "${LANGUAGES[@]}" | sort | tr '\n' ' ')"
actual="$( ((${#found[@]} == 0)) || printf '%s\n' "${found[@]}" | sort | tr '\n' ' ')"
shown="${actual% }"
[[ "$actual" == "$expected" ]] || fail "언어 폴더가 ${expected% } 와 다릅니다 (지금: ${shown:-없음})"

for language in "${LANGUAGES[@]}"; do
  dir="$metadata/$language"
  [[ -d "$dir" ]] || continue

  for key in "${REQUIRED[@]}"; do
    path="$dir/$key.txt"
    if [[ ! -f "$path" || -z "$(value "$path")" ]]; then
      fail "$language/$key.txt 가 없거나 비어 있습니다"
    fi
  done

  for limit in name:30 subtitle:30 promotional_text:170 description:4000 release_notes:4000; do
    key="${limit%%:*}"
    max="${limit#*:}"
    path="$dir/$key.txt"
    [[ -f "$path" ]] || continue
    text="$(value "$path")"
    ((${#text} <= max)) || fail "$language/$key.txt 가 ${#text}자로 한도 ${max}자를 넘습니다"
  done

  path="$dir/keywords.txt"
  if [[ -f "$path" ]]; then
    keywords="$(value "$path")"
    bytes="$(printf '%s' "$keywords" | LC_ALL=C wc -c | tr -d ' ')"
    ((bytes <= KEYWORDS_BYTE_LIMIT)) ||
      fail "$language/keywords.txt 가 ${bytes}바이트로 한도 ${KEYWORDS_BYTE_LIMIT}바이트(UTF-8)를 넘습니다"
    if [[ -n "$keywords" ]]; then
      # 끝 쉼표도 빈 항목으로 보려고 끝에 표시를 붙여 나눈다.
      IFS=, read -r -a items <<<"$keywords,#"
      unset 'items[${#items[@]}-1]'
      for item in "${items[@]}"; do
        if [[ -z "${item//[[:space:]]/}" ]]; then
          fail "$language/keywords.txt 에 빈 항목이 있습니다 (쉼표가 겹치거나 앞뒤에 있음)"
          break
        fi
      done
    fi
  fi

  for path in "$dir"/*_url.txt; do
    url="$(value "$path")"
    [[ -z "$url" || "$url" == https://* ]] || fail "$language/$(basename "$path") 는 https:// 로 시작해야 합니다: $url"
  done

  path="$dir/privacy_url.txt"
  if [[ -f "$path" && -n "$privacy_policy" ]]; then
    url="$(value "$path")"
    [[ -z "$url" || "$url" == "$privacy_policy" ]] ||
      fail "$language/privacy_url.txt 가 앱의 처리방침 주소와 다릅니다: $url (앱: $privacy_policy)"
  fi
done

if ((failures > 0)); then
  echo "FAIL 스토어 메타데이터 ${failures}개" >&2
  exit 1
fi
echo "OK 스토어 메타데이터 언어 ${#LANGUAGES[@]}개 (${LANGUAGES[*]})"
