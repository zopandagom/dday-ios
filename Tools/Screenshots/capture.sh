#!/bin/bash
# App Store 스크린샷 세트를 만든다 (docs/PRODUCT.md §3 "태그 출시").
# 결과: fastlane/screenshots/<ko|en-US>/01-home.png 02-detail.png 03-timeline.png 04-calendar.png 05-editor.png 06-widget.png
#   (6.9인치 1320×2868, 알파 없음, 설명 문구를 얹은 합성본). 원본 화면은 build/screenshots/<언어>/ 에 남고,
#   마지막에 Tools/Screenshots/compose.sh 가 문구(captions/<언어>.tsv)를 얹어 레포 세트를 바꾸고 검사한다.
#
# 사용: Tools/Screenshots/capture.sh [언어...]   (기본: ko en-US. 준 언어 폴더만 바꾼다)
#
# 주의: 전용 시뮬레이터 "DDay Screenshots iPhone 17 Pro Max" 를 매번 지운다(erase).
#   이름이 정확히 같은 기기만 쓰고(없으면 만든다), 사용자의 다른 시뮬레이터는 건드리지 않는다.
#   같은 이름의 기기를 다른 용도로 쓰지 않는다. 끝난 뒤 기기는 켠 채 둔다(결과 확인용).
#
# 하는 일: 전용 기기 erase·부팅 → 상태 막대 고정(9:41·신호·배터리 가득) → Debug 빌드·설치 →
#   언어·장면마다 앱을 `-DDayScreenshot <장면>` 으로 실행(DEBUG 촬영 모드: 메모리 저장소·샘플 데이터·고정 오늘) →
#   앱이 data 컨테이너 tmp/dday-screenshot-state 에 `ready` 를 쓰면 화면이 멈출 때까지 찍고 → 알파 제거(flatten.swift).
#   같은 언어 안에서 두 장면의 PNG 가 같으면(장면이 열리지 않음) 실패한다.
#   모든 장이 성공한 뒤에만 compose.sh 가 fastlane/screenshots 를 바꾼다. 상태 막대 override 는 끝날 때(실패 포함) 지운다.
#
# 환경 변수 (시험·문제 재현용, 없으면 기본 동작):
#   SCREENSHOT_SCHEME           빌드할 스킴 (기본 DDay)
#   SCREENSHOT_SCENES_OVERRIDE  주면 장면 값 대신 이 값을 앱에 넘긴다(파일 이름은 그대로). 실패 경로 시험용
#
# 상태 막대 정리 확인: 끝난 뒤 `xcrun simctl status_bar <udid> list` 출력이
#   "Current Status Bar Overrides:" 와 "=============================" 두 줄뿐이면 정리된 것이다
#   (override 중에는 그 아래에 Time: 9:41 등 값이 붙는다).
set -euo pipefail

cd "$(dirname "$0")/../.."

device_name="DDay Screenshots iPhone 17 Pro Max"
device_type_name="iPhone 17 Pro Max"
device_type_id="com.apple.CoreSimulator.SimDeviceType.iPhone-17-Pro-Max"
scheme="${SCREENSHOT_SCHEME:-DDay}"
scenes_override="${SCREENSHOT_SCENES_OVERRIDE:-}"
work_dir="build/screenshots"
derived_data="$work_dir/DerivedData"
app_path="$derived_data/Build/Products/Debug-iphonesimulator/DDay.app"
output_dir="fastlane/screenshots"
scenes=(01-home:home 02-detail:detail 03-timeline:timeline 04-calendar:calendar 05-editor:editor 06-widget:widget)

say() { echo "capture: $*"; }
die() {
  echo "capture: 실패: $*" >&2
  exit 1
}

language_arguments() {
  case "$1" in
    ko) echo '-AppleLanguages (ko) -AppleLocale ko_KR' ;;
    en-US) echo '-AppleLanguages (en-US) -AppleLocale en_US' ;;
    *) return 1 ;;
  esac
}

languages=("$@")
((${#languages[@]} > 0)) || languages=(ko en-US)
for language in "${languages[@]}"; do
  language_arguments "$language" >/dev/null || {
    echo "capture: 모르는 언어: $language (ko, en-US 만)" >&2
    exit 2
  }
done

# iPhone 17 Pro Max 를 지원하는 iOS 런타임 중 버전이 가장 높은 것의 id.
find_runtime() {
  xcrun simctl list runtimes available -j | python3 -c '
import json, sys
name = sys.argv[1]
best = None
for runtime in json.load(sys.stdin)["runtimes"]:
    if runtime.get("platform") != "iOS" or not runtime.get("isAvailable", True):
        continue
    if not any(t.get("name") == name for t in runtime.get("supportedDeviceTypes", [])):
        continue
    version = tuple(int(p) for p in runtime["version"].split(".") if p.isdigit())
    if best is None or version > best[0]:
        best = (version, runtime["identifier"])
if best:
    print(best[1])
' "$device_type_name"
}

# 이름이 정확히 같은 사용 가능한 기기의 udid (여럿이면 첫 번째). 없으면 만든다.
ensure_device() {
  local udid runtime
  udid=$(xcrun simctl list devices available -j | python3 -c '
import json, sys
name = sys.argv[1]
for devices in json.load(sys.stdin)["devices"].values():
    for device in devices:
        if device.get("name") == name and device.get("isAvailable", False):
            print(device["udid"])
            sys.exit(0)
' "$device_name")
  if [[ -z "$udid" ]]; then
    runtime=$(find_runtime)
    [[ -n "$runtime" ]] || die "$device_type_name 를 지원하는 iOS 런타임이 없음"
    udid=$(xcrun simctl create "$device_name" "$device_type_id" "$runtime") || die "기기를 만들지 못함"
  fi
  echo "$udid"
}

# 앱의 준비 표시 파일을 0.2초 간격으로 최대 30초 기다린다.
wait_marker() {
  local marker="$1" label="$2" content
  for _ in $(seq 150); do
    if [[ -f "$marker" ]]; then
      content=$(<"$marker")
      case "$content" in
        ready) return 0 ;;
        failed*) die "앱이 장면을 열지 못함: $label ($content)" ;;
      esac
    fi
    sleep 0.2
  done
  die "앱 준비 시간 초과: $label"
}

# 0.5초 간격으로 찍어 직전 장과 바이트가 같으면 그 장을 쓴다(최대 20장).
capture_stable() {
  local output="$1" label="$2" previous="$work_dir/previous.png" current="$work_dir/current.png"
  rm -f "$previous" "$current"
  sleep 0.5
  for _ in $(seq 20); do
    xcrun simctl io "$udid" screenshot --type=png "$current" >/dev/null 2>&1 || die "캡처 실패: $label"
    if [[ -f "$previous" ]] && cmp -s "$previous" "$current"; then
      mv "$current" "$output"
      rm -f "$previous"
      return 0
    fi
    mv "$current" "$previous"
    sleep 0.5
  done
  die "화면이 안정되지 않음: $label"
}

# 1. 전용 기기 준비
udid=$(ensure_device)
cleanup() { xcrun simctl status_bar "$udid" clear >/dev/null 2>&1 || true; }
trap cleanup EXIT
say "기기 $device_name ($udid) 를 지우고 부팅합니다"
xcrun simctl shutdown "$udid" >/dev/null 2>&1 || true
xcrun simctl erase "$udid"
xcrun simctl boot "$udid"
xcrun simctl bootstatus "$udid" -b >/dev/null
xcrun simctl ui "$udid" appearance light

# 2. 상태 막대 고정 (charged 는 번개가 보여 discharging 100)
xcrun simctl status_bar "$udid" override --time 9:41 --dataNetwork wifi --wifiMode active --wifiBars 3 \
  --cellularMode active --cellularBars 4 --operatorName '' --batteryState discharging --batteryLevel 100

# 3·4. 생성·Debug 빌드·설치 (빌드 로그는 build/ 아래, 실패하면 오류 줄만 보인다)
mkdir -p "$work_dir"
say "워크스페이스 생성·Debug 빌드 ($scheme)"
mise exec -- tuist generate --no-open >/dev/null
build_log="$work_dir/build.log"
if ! mise exec -- xcodebuild build -workspace DDay.xcworkspace -scheme "$scheme" -configuration Debug \
  -destination "id=$udid" -derivedDataPath "$derived_data" CODE_SIGNING_ALLOWED=NO -quiet >"$build_log" 2>&1; then
  grep -m 20 -e 'error:' "$build_log" >&2 || true
  die "빌드 실패 (로그: $build_log)"
fi
xcrun simctl install "$udid" "$app_path"
# 번들 ID 는 빌드한 앱에서 읽는다 (Env.bundleIdPrefix 를 복제하지 않으려고).
bundle_id=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$app_path/Info.plist") ||
  die "빌드한 앱에서 번들 ID 를 읽지 못했습니다: $app_path/Info.plist"

# 5. 언어·장면마다 촬영 (먼저 build/screenshots/<언어> 에 모은다)
for language in "${languages[@]}"; do
  read -r -a launch_arguments <<<"$(language_arguments "$language")"
  staging="$work_dir/$language"
  rm -rf "$staging"
  mkdir -p "$staging"
  for entry in "${scenes[@]}"; do
    file="${entry%%:*}"
    scene="${scenes_override:-${entry#*:}}"
    label="$language/$file"
    xcrun simctl terminate "$udid" "$bundle_id" >/dev/null 2>&1 || true
    container=$(xcrun simctl get_app_container "$udid" "$bundle_id" data)
    marker="$container/tmp/dday-screenshot-state"
    rm -f "$marker"
    say "$label 촬영"
    xcrun simctl launch "$udid" "$bundle_id" "${launch_arguments[@]}" -DDayScreenshot "$scene" >/dev/null
    wait_marker "$marker" "$label"
    capture_stable "$work_dir/raw.png" "$label"
    xcrun swift Tools/Screenshots/flatten.swift "$work_dir/raw.png" "$staging/$file.png"
  done
  xcrun simctl terminate "$udid" "$bundle_id" >/dev/null 2>&1 || true

  # 장면이 열리지 않아 앞 장면 화면이 그대로 찍히면(예: 기념일 목록 push 가 버려짐) 두 장이 같다
  shots=("$staging"/*.png)
  for ((i = 0; i < ${#shots[@]}; i++)); do
    for ((j = i + 1; j < ${#shots[@]}; j++)); do
      cmp -s "${shots[i]}" "${shots[j]}" &&
        die "$language: $(basename "${shots[i]}") 와 $(basename "${shots[j]}") 가 같은 화면"
    done
  done
done

# 6. 설명 문구를 얹어 합성하고, 모두 성공했을 때만 레포 세트를 바꾼 뒤 검사한다 (compose.sh)
rm -f "$work_dir/raw.png"
./Tools/Screenshots/compose.sh "${languages[@]}" || die "합성 실패: $output_dir 를 커밋하지 않는다"
