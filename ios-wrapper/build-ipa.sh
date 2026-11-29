#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
IOS="$ROOT/ios-wrapper"
OUTPUT="${1:-$IOS/output/ISFNTIR-SKY-unsigned.ipa}"
DERIVED="$IOS/build/DerivedData"
MOBILE_URL="${GEV_MOBILE_APP_URL:-}"

if [[ -z "$MOBILE_URL" ]]; then
  echo "Set GEV_MOBILE_APP_URL to the HTTPS URL of the deployed app server." >&2
  echo "The packaged frontend alone cannot serve the app's /api endpoints." >&2
  exit 2
fi

node "$IOS/configure-mobile-wrapper.mjs" "$MOBILE_URL"

cd "$ROOT"
npm ci --prefix "$IOS"
if [[ ! -d "$IOS/platforms/ios" ]]; then
  (cd "$IOS" && npx --yes cordova@12.0.0 platform add ios)
fi
(cd "$IOS" && npx --yes cordova@12.0.0 prepare ios)

ICON_SET="$IOS/platforms/ios/App/Assets.xcassets/AppIcon.appiconset"
sips -s format png -z 120 120 "$IOS/resources/icon-512.png" \
  --out "$ICON_SET/icon-60@2x.png" >/dev/null
sips -s format png -z 180 180 "$IOS/resources/icon-512.png" \
  --out "$ICON_SET/icon-60@3x.png" >/dev/null
sips -s format png -z 1024 1024 "$IOS/resources/icon-512.png" \
  --out "$ICON_SET/icon-1024.png" >/dev/null
cat >"$ICON_SET/Contents.json" <<'EOF'
{
  "images": [
    { "filename": "icon-60@2x.png", "idiom": "universal", "platform": "ios", "size": "60x60", "scale": "2x" },
    { "filename": "icon-60@3x.png", "idiom": "universal", "platform": "ios", "size": "60x60", "scale": "3x" },
    { "filename": "icon-1024.png", "idiom": "ios-marketing", "platform": "ios", "size": "1024x1024", "scale": "1x" }
  ],
  "info": { "author": "xcode", "version": 1 }
}
EOF

xcodebuild \
  -project "$IOS/platforms/ios/App.xcodeproj" \
  -scheme App \
  -configuration Release \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -derivedDataPath "$DERIVED" \
  CODE_SIGNING_ALLOWED=NO \
  build

APP="$DERIVED/Build/Products/Release-iphoneos/ISFNTIR SKY.app"
WORK="$(mktemp -d "${TMPDIR%/}/isfntir-ipa.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/Payload" "$(dirname "$OUTPUT")"
cp -R "$APP" "$WORK/Payload/ISFNTIR SKY.app"
(cd "$WORK" && /usr/bin/zip -qry "$OUTPUT" Payload)
printf 'Created unsigned IPA: %s\n' "$OUTPUT"
