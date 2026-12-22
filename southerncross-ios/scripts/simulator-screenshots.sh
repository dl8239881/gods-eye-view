#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="${1:-$ROOT/screenshots}"
DERIVED="$ROOT/build/SimDerived"
BUNDLE="com.dylanlang.southerncross"

mkdir -p "$OUT"
cd "$ROOT"

DEVICE_NAME="${DEVICE_NAME:-iPhone 16}"
UDID="$(xcrun simctl list devices available | awk -F '[()]' -v name="$DEVICE_NAME" '$0 ~ name && $0 ~ /Shutdown|Booted/ { print $2; exit }')"
if [[ -z "${UDID}" ]]; then
  UDID="$(xcrun simctl list devices available | awk -F '[()]' '/iPhone/ && /Shutdown|Booted/ { print $2; exit }')"
fi
echo "Using simulator $UDID"

xcrun simctl boot "$UDID" || true
xcrun simctl bootstatus "$UDID" -b

xcodebuild \
  -project SouthernCross.xcodeproj \
  -scheme SouthernCross \
  -configuration Debug \
  -sdk iphonesimulator \
  -destination "id=$UDID" \
  -derivedDataPath "$DERIVED" \
  CODE_SIGNING_ALLOWED=NO \
  build

APP="$DERIVED/Build/Products/Debug-iphonesimulator/SouthernCross.app"
xcrun simctl uninstall "$UDID" "$BUNDLE" || true
xcrun simctl install "$UDID" "$APP"

# Seed a few simulator contacts for the import screenshot.
xcrun simctl privacy "$UDID" grant contacts "$BUNDLE" || true
xcrun simctl privacy "$UDID" grant location "$BUNDLE" || true
xcrun simctl privacy "$UDID" grant notifications "$BUNDLE" || true

launch_shot() {
  local name="$1"
  shift
  xcrun simctl terminate "$UDID" "$BUNDLE" || true
  xcrun simctl launch "$UDID" "$BUNDLE" "$@"
  sleep 3
  xcrun simctl io "$UDID" screenshot "$OUT/${name}.png"
}

launch_shot splash -SCBHoldSplash
launch_shot lock -SCBSetupPIN 2580 -SCBSkipOnboarding -SCBScreen lock
launch_shot home -SCBSetupPIN 2580 -SCBUnlock -SCBSkipOnboarding -SCBScreen home
launch_shot invest -SCBSetupPIN 2580 -SCBUnlock -SCBSkipOnboarding -SCBScreen invest
sleep 8
xcrun simctl io "$UDID" screenshot "$OUT/invest-quotes.png"
launch_shot stock -SCBSetupPIN 2580 -SCBUnlock -SCBSkipOnboarding -SCBScreen stock
sleep 6
xcrun simctl io "$UDID" screenshot "$OUT/stock-chart.png"
launch_shot pay -SCBSetupPIN 2580 -SCBUnlock -SCBSkipOnboarding -SCBScreen pay
launch_shot card -SCBSetupPIN 2580 -SCBUnlock -SCBSkipOnboarding -SCBScreen card
launch_shot contacts -SCBSetupPIN 2580 -SCBUnlock -SCBSkipOnboarding -SCBScreen contacts
launch_shot wallet -SCBSetupPIN 2580 -SCBUnlock -SCBSkipOnboarding -SCBScreen wallet
launch_shot goals -SCBSetupPIN 2580 -SCBUnlock -SCBSkipOnboarding -SCBScreen goals
launch_shot alerts -SCBSetupPIN 2580 -SCBUnlock -SCBSkipOnboarding -SCBScreen alerts
launch_shot widgets -SCBSetupPIN 2580 -SCBUnlock -SCBSkipOnboarding -SCBScreen widgets
launch_shot request -SCBSetupPIN 2580 -SCBUnlock -SCBSkipOnboarding -SCBScreen request

# Face ID enroll + lock screen, best effort on hosted simulators.
xcrun simctl spawn "$UDID" notifyutil -s com.apple.BiometricKit.enrollmentChanged 1 || true

# CarPlay window, best effort.
osascript <<'APPLESCRIPT' || true
tell application "Simulator" to activate
delay 1
tell application "System Events"
  tell process "Simulator"
    try
      click menu item "CarPlay" of menu "External Displays" of menu item "External Displays" of menu "I/O" of menu bar 1
    end try
  end tell
end tell
APPLESCRIPT
sleep 2
xcrun simctl io "$UDID" screenshot "$OUT/carplay-phone.png" || true
# Capture the whole desktop in case the CarPlay window is separate.
screencapture -x "$OUT/carplay.png" || true

echo "Wrote screenshots to $OUT"
ls -la "$OUT"
