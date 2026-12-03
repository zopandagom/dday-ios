#!/bin/bash
# 캡처한 앱 화면에 설명 문구를 얹어 스토어 스크린샷 세트를 만든다 (docs/PRODUCT.md §2 "스토어 문구·스크린샷").
# 부르는 곳: Tools/Screenshots/capture.sh 의 마지막 단계. 문구만 고쳤으면 캡처 없이 이것만 돌린다(몇 초).
#
# 사용: Tools/Screenshots/compose.sh [언어...]   (기본: ko en-US)
#   입력: build/screenshots/<언어>/<줄기>.png (capture.sh 가 찍어 알파를 없앤 원본 화면)
#   문구: Tools/Screenshots/captions/<언어>.tsv (`<줄기>\t<첫 줄>\t<둘째 줄>`, 줄 순서 = 스토어 순서)
#   결과: fastlane/screenshots/<언어>/<줄기>.png (compose.swift, 1320×2868·알파 없음)
#   모든 언어의 문구 파일 줄기 목록이 같아야 하고(언어마다 같은 이름 세트), 모든 언어가 합성된 뒤에만 레포 세트를 바꾼다.
#   끝에 .github/scripts/check-store-screenshots.sh 로 세트를 검사한다.
set -euo pipefail

cd "$(dirname "$0")/../.."

work_dir="build/screenshots"
captions_dir="Tools/Screenshots/captions"
output_dir="fastlane/screenshots"
font="Projects/Shared/DesignSystem/Sources/Fonts/Jua-Regular.ttf"

die() {
  echo "compose: FAIL $*" >&2
  exit 1
}

languages=("$@")
((${#languages[@]} > 0)) || languages=(ko en-US)

# 문구 파일의 줄기 목록 (주석·빈 줄 제외).
stems() { { grep -v -e '^#' -e '^[[:space:]]*$' "$1" || true; } | cut -f1; }

reference=""
for language in "${languages[@]}"; do
  captions="$captions_dir/$language.tsv"
  [[ -f "$captions" ]] || die "문구 파일이 없습니다: $captions"
  current="$(stems "$captions")"
  [[ -n "$current" ]] || die "문구가 없습니다: $captions"
  if [[ -z "$reference" ]]; then
    reference="$current"
  elif [[ "$current" != "$reference" ]]; then
    die "$captions 의 줄기 목록이 ${languages[0]} 와 다릅니다"
  fi
  [[ -d "$work_dir/$language" ]] || die "원본 화면이 없습니다: $work_dir/$language (먼저 Tools/Screenshots/capture.sh)"
done

composed="$work_dir/composed"
rm -rf "$composed"
for language in "${languages[@]}"; do
  xcrun swift Tools/Screenshots/compose.swift "$captions_dir/$language.tsv" "$work_dir/$language" "$composed/$language" "$font" ||
    die "$language 합성 실패"
done

# 모두 성공했을 때만 레포 세트를 바꾼다.
for language in "${languages[@]}"; do
  mkdir -p "$output_dir/$language"
  rm -f "$output_dir/$language"/*.png
  cp "$composed/$language"/*.png "$output_dir/$language/"
done

./.github/scripts/check-store-screenshots.sh "$output_dir" || die "세트 검사 실패: $output_dir 를 커밋하지 않는다"
