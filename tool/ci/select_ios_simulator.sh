#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
mkdir -p test-results
xcrun simctl list devices available --json > test-results/simulators.json

simulator_id=$(ruby -rjson -rrubygems/version -e '
  devices = JSON.parse(File.read("test-results/simulators.json")).fetch("devices")
  runtimes = devices.keys.select { |key| key.include?(".iOS-") }
  runtimes.sort_by! { |key| Gem::Version.new(key.split(".iOS-").last.tr("-", ".")) }
  runtimes.reverse_each do |runtime|
    phone = devices.fetch(runtime).find { |d| d["isAvailable"] && d["name"].start_with?("iPhone") }
    if phone
      puts phone.fetch("udid")
      exit
    end
  end
  abort "No available iPhone simulator in the selected Xcode image."
')

# bootstatus will fail if boot failed for a reason other than an already booted phone.
xcrun simctl boot "$simulator_id" || true
xcrun simctl bootstatus "$simulator_id" -b
printf 'IOS_SIMULATOR_ID=%s\n' "$simulator_id" >> "${CM_ENV:?Codemagic CM_ENV is missing}"
