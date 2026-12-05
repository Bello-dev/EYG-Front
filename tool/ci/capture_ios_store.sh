#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."

result="$PWD/test-results"
output="$result/ios-store-screenshots"
bundle=org.educateyounggirls.omundu
app=build/ios/iphonesimulator/Runner.app
mkdir -p "$output"
xcrun simctl list devices available --json > "$result/ios-store-simulators.json"

select_device() {
  ruby -rjson -rrubygems/version -e '
    devices = JSON.parse(File.read(ARGV.shift)).fetch("devices")
    model = Regexp.new(ARGV.shift)
    ios = devices.keys.grep(/\.iOS-/).sort_by { |key| Gem::Version.new(key.split(".iOS-").last.tr("-", ".")) }
    ios.reverse_each do |runtime|
      device = devices.fetch(runtime).find { |candidate| candidate["isAvailable"] && model.match?(candidate.fetch("name")) }
      if device
        puts device.fetch("udid")
        exit
      end
    end
    abort "No installed simulator matches #{model.inspect}"
  ' "$result/ios-store-simulators.json" "$1"
}

phone=$(select_device '^iPhone (17 Pro|16 Pro|17)$')
tablet=$(select_device '^iPad Pro 13-inch')
device=
trap 'if [[ -n "$device" ]]; then xcrun simctl shutdown "$device" >/dev/null 2>&1 || true; fi' EXIT

flutter build ios --simulator --debug --no-pub \
  --target=integration_test/app_store_screenshot_app.dart \
  --dart-define=OMUNDU_STORE_SCREENSHOTS=true \
  --dart-define=FLAVOR=prod \
  --dart-define=API_BASE_URL=http://127.0.0.1:9/api \
  2>&1 | tee "$result/ios-store-build.log"
kernel="$app/Frameworks/App.framework/flutter_assets/kernel_blob.bin"
if [[ ! -f "$kernel" ]] || ! LC_ALL=C grep -aq 'Missing Omundu screenshot launch route' "$kernel"; then
  echo 'The simulator binary does not contain the dedicated screenshot entry point.' >&2
  exit 1
fi

capture_device() {
  device=$1
  local family=$2 dimensions=$3 locale screen container ready path size token stdout stderr
  xcrun simctl boot "$device" || true
  xcrun simctl bootstatus "$device" -b
  xcrun simctl ui "$device" appearance light
  xcrun simctl status_bar "$device" override --time '9:41' \
    --dataNetwork wifi --wifiMode active --wifiBars 3 \
    --cellularMode active --cellularBars 4 --batteryState discharging --batteryLevel 100
  xcrun simctl install "$device" "$app"
  container=$(xcrun simctl get_app_container "$device" "$bundle" data)
  for locale in fr-FR en-GB; do
    mkdir -p "$output/$locale/$family"
    for screen in 00-welcome 00-home 01-catalogue 02-course 03-lesson 04-quiz 05-certificate; do
      token="$locale-$screen"
      ready="$container/Documents/store-screenshot-$token.ready"
      local issues="$container/Documents/store-screenshot-$token.issues"
      rm -f "$ready" "$issues"
      stdout="$result/ios-store-$family-$locale-$screen.stdout.log"
      stderr="$result/ios-store-$family-$locale-$screen.stderr.log"
      xcrun simctl launch --terminate-running-process \
        --stdout="$stdout" --stderr="$stderr" "$device" "$bundle" \
        --enable-checked-mode --verify-entry-points \
        "--route=/omundu-store-screenshot/$locale/$screen"
      for _ in {1..65}; do
        [[ -f "$ready" ]] && break
        sleep 1
      done
      if [[ -s "$issues" ]]; then
        printf 'Render notes for %s/%s/%s:\n' "$family" "$locale" "$screen"
        tail -80 "$issues"
      fi
      if [[ ! -f "$ready" ]]; then
        xcrun simctl io "$device" screenshot "$result/ios-store-diagnostic.png" || true
        for log in "$stdout" "$stderr"; do
          if [[ -s "$log" ]]; then tail -120 "$log"; fi
        done
        xcrun simctl spawn "$device" log show --last 1m --predicate 'process == "Runner"' \
          > "$result/ios-store-launch.log" 2>&1 || true
        grep -Ei 'flutter|fatal|error|exception' "$result/ios-store-launch.log" | tail -60 || true
        echo "Omundu did not finish rendering $family/$locale/$screen" >&2
        return 1
      fi
      path="$output/$locale/$family/$screen.png"
      xcrun simctl io "$device" screenshot "$path"
      size=$(sips -g pixelWidth -g pixelHeight "$path" | awk '/pixel(Width|Height):/ {print $2}' | paste -sdx -)
      if [[ "$size" != "$dimensions" ]]; then
        echo "Unexpected $family screenshot dimensions: $size (expected $dimensions)" >&2
        return 1
      fi
    done
  done
  xcrun simctl shutdown "$device"
  device=
}

exec > >(tee "$result/ios-store-capture.log") 2>&1
capture_device "$phone" iphone 1206x2622
capture_device "$tablet" ipad 2064x2752
(cd "$output" && zip -r "$result/ios-store-screenshots.zip" fr-FR en-GB)
