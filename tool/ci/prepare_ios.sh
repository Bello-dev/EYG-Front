#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."

if [[ "$(uname -s)" != Darwin ]]; then
  echo "This workflow requires the Codemagic macOS machine."
  exit 1
fi
mkdir -p test-results
flutter --version | tee test-results/flutter-version.txt
xcodebuild -version | tee test-results/xcode-version.txt
pod --version | tee test-results/cocoapods-version.txt

# Hydrate the ignored client configuration, never an Apple .p8 or service account.
if [[ -n "${FIREBASE_IOS_PLIST_BASE64:-}" ]]; then
  ruby -rbase64 -e '
    content = Base64.strict_decode64(ENV.fetch("FIREBASE_IOS_PLIST_BASE64").strip)
    File.binwrite("ios/Runner/GoogleService-Info.plist", content)
  '
fi
if [[ ! -f ios/Runner/GoogleService-Info.plist ]]; then
  echo "Missing FIREBASE_IOS_PLIST_BASE64 in the omundu_ios variable group."
  exit 1
fi
/usr/bin/plutil -lint ios/Runner/GoogleService-Info.plist
bundle=$(/usr/libexec/PlistBuddy -c 'Print :BUNDLE_ID' ios/Runner/GoogleService-Info.plist)
project=$(/usr/libexec/PlistBuddy -c 'Print :PROJECT_ID' ios/Runner/GoogleService-Info.plist)
[[ "$bundle" == org.educateyounggirls.omundu ]] || { echo 'Wrong Firebase Bundle ID'; exit 1; }
[[ "$project" == mentorher-eyg ]] || { echo 'Wrong Firebase project'; exit 1; }

flutter pub get --enforce-lockfile
# Flutter performs the SwiftPM migration and CocoaPods fallback when launching iOS.
flutter precache --ios
