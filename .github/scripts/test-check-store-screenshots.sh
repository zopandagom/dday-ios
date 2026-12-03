#!/bin/bash
# check-store-screenshots.sh 가 불완전한 스크린샷 세트를 실패로 보는지 가짜 sips 로 확인한다 (이미지 파일 없이).
# make test-release-tag 가 실행하고, make test(로컬·CI)가 그것을 포함한다.
# 사용: test-check-store-screenshots.sh [검사 스크립트]   (기본: 이 스크립트 옆의 check-store-screenshots.sh)
#   1 두 언어 같은 세트 통과, 2 크기 틀림 실패, 3 알파 있음 실패, 4 언어끼리 파일 목록 다름 실패,
#   5 PNG 아닌 파일 실패(.DS_Store 는 무시), 6 빈 언어 폴더 실패, 7 11장 실패, 8 언어 폴더 없음 실패, 9 폴더 없음 실패
# 출력 문구를 비교하므로 check-store-screenshots.sh 의 형식을 바꾸면 여기도 고친다.
set -euo pipefail

check="${1:-$(dirname "${BASH_SOURCE[0]}")/check-store-screenshots.sh}"
check="$(cd "$(dirname "$check")" && pwd)/$(basename "$check")"
[[ -x "$check" ]] || { echo "검사 스크립트를 실행할 수 없습니다: $check" >&2; exit 1; }

tmp=$(mktemp -d "${TMPDIR:-/tmp}/dday-store-screenshots.XXXXXX")
trap 'rm -rf "$tmp"' EXIT

# 가짜 sips: 파일 내용 "<너비> <높이> <yes|no>" 를 진짜 sips -g 출력 형식으로 쓴다.
cat >"$tmp/sips" <<'EOF'
#!/bin/bash
file="${!#}"
read -r w h a <"$file"
printf '%s\n  pixelWidth: %s\n  pixelHeight: %s\n  hasAlpha: %s\n' "$file" "$w" "$h" "$a"
EOF
chmod +x "$tmp/sips"
export SIPS="$tmp/sips"

failures=0
ok() { echo "ok   $1"; }
fail() {
  echo "FAIL $1: $2"
  [[ -z ${3:-} ]] || sed -n '1,12s/^/       /p' <<<"$3"
  failures=$((failures + 1))
}

# shots <폴더> <언어/파일=너비 높이 알파>…: 스크린샷 폴더를 새로 만든다. "<언어>/" 만 주면 빈 언어 폴더.
shots() {
  local dir="$1"
  shift
  rm -rf "$dir"
  mkdir -p "$dir"
  for entry in "$@"; do
    if [[ "$entry" == */ ]]; then
      mkdir -p "$dir/$entry"
      continue
    fi
    mkdir -p "$dir/$(dirname "${entry%%=*}")"
    printf '%s\n' "${entry#*=}" >"$dir/${entry%%=*}"
  done
}

# run <이름> <기대 종료(pass|fail)> <출력(통과면 stdout, 실패면 stderr)에 있어야 할 문구> <폴더>
run() {
  local name="$1" want="$2" needle="$3" dir="$4" s
  "$check" "$dir" >"$tmp/out" 2>"$tmp/err" && s=0 || s=$?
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

good="1320 2868 no"
dir="$tmp/screenshots"

shots "$dir" "ko/01.png=$good" "ko/02.png=$good" "en-US/01.png=$good" "en-US/02.png=$good" "ko/.DS_Store=x"
run "1 두 언어 같은 세트면 통과" pass "OK 스토어 스크린샷: en-US ko 각 2장" "$dir"

shots "$dir" "ko/01.png=1290 2796 no"
run "2 크기가 틀리면 실패" fail "ko/01.png 크기 1290×2796 (필요: 1320×2868)" "$dir"

shots "$dir" "ko/01.png=1320 2868 yes"
run "3 알파가 있으면 실패" fail "ko/01.png 에 알파가 있습니다" "$dir"

shots "$dir" "ko/01.png=$good" "ko/02.png=$good" "en-US/01.png=$good"
run "4 언어끼리 파일 목록이 다르면 실패" fail "ko 의 파일 목록이 en-US 와 다릅니다 (01.png 02.png / 01.png)" "$dir"

shots "$dir" "ko/01.png=$good" "ko/02.jpg=$good"
run "5 PNG 가 아닌 파일은 실패" fail "ko/02.jpg 는 PNG 파일이 아닙니다" "$dir"

shots "$dir" "ko/01.png=$good" "en-US/"
run "6 빈 언어 폴더는 실패" fail "en-US 는 PNG 가 0장입니다 (필요: 1~10장)" "$dir"

many=()
for i in 01 02 03 04 05 06 07 08 09 10 11; do many+=("ko/$i.png=$good"); done
shots "$dir" "${many[@]}"
run "7 11장이면 실패" fail "ko 는 PNG 가 11장입니다 (필요: 1~10장)" "$dir"

shots "$dir"
run "8 언어 폴더가 없으면 실패" fail "언어 폴더가 없습니다" "$dir"

run "9 폴더가 없으면 실패" fail "폴더가 없습니다: $tmp/none" "$tmp/none"

if ((failures > 0)); then
  echo "FAIL 스토어 스크린샷 검사 테스트 ${failures}개"
  exit 1
fi
echo "OK 스토어 스크린샷 검사 테스트"
