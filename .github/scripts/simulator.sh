#!/usr/bin/env bash
# everything the UI tests need from the simulator.
set -euo pipefail

build() {
  xcodebuild -project Echoes.xcodeproj -scheme Echoes -destination "id=$UDID" -derivedDataPath build "$@"
}

case $1 in
  boot)
    udid=$(xcrun simctl list devices available -j | jq -r '[.devices[][] | select(.name == "iPhone 17e")] | last | .udid')
    xcrun simctl boot "$udid"
    echo "UDID=$udid" >> "$GITHUB_ENV"
    ;;
  build)
    build -quiet build-for-testing
    ;;
  prepare)
    xcrun simctl bootstatus "$UDID"
    xcrun simctl status_bar "$UDID" override --time 9:41 --batteryState charged --batteryLevel 100
    files=$(xcrun simctl get_app_container "$UDID" com.apple.DocumentsApp groups | awk '/FileProvider.LocalStorage/ {print $2}')
    mkdir -p "$files/File Provider Storage/Chat backup"
    echo "The password is lighthouse." > "$files/File Provider Storage/notes.md"
    ;;
  test)
    build -resultBundlePath "results/$2.xcresult" -only-testing "EchoesUITests/EchoesUITests/$2" test-without-building
    ;;
  export)
    for result in results/*.xcresult; do
      xcrun xcresulttool export attachments --path "$result" --output-path "shots/$(basename "$result" .xcresult)"
    done
    ;;
esac
