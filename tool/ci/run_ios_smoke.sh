#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
: "${IOS_SIMULATOR_ID:?Start the iPhone simulator before running this step}"
mkdir -p test-results/screenshots
trap 'xcrun simctl shutdown "$IOS_SIMULATOR_ID" >/dev/null 2>&1 || true' EXIT

# No production backend, demo credentials, OTP request or user modification.
flutter drive --no-pub \
  --driver=test_driver/ios_driver.dart \
  --target=integration_test/ios_smoke_test.dart \
  --device-id="$IOS_SIMULATOR_ID" \
  --dart-define=FLAVOR=dev \
  --dart-define=IOS_CI_SMOKE=true \
  --dart-define=API_BASE_URL=http://127.0.0.1:9/api \
  --timeout=600 \
  --screenshot=test-results/screenshots \
  2>&1 | tee test-results/ios-smoke.log
