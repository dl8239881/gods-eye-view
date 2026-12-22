#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUTPUT="${1:-$ROOT/build/SouthernCross.ipa}"
DERIVED="$ROOT/build/DerivedData"

cd "$ROOT"

xcodebuild \
  -project SouthernCross.xcodeproj \
  -scheme SouthernCross \
  -configuration Release \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -derivedDataPath "$DERIVED" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  build

APP="$DERIVED/Build/Products/Release-iphoneos/SouthernCross.app"
WIDGET="$APP/PlugIns/SouthernCrossWidgets.appex"
if [[ ! -d "$WIDGET" ]]; then
  printf 'Widget extension missing from %s\n' "$APP" >&2
  exit 1
fi
WORK="$(mktemp -d "${TMPDIR%/}/southerncross-ipa.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/Payload" "$(dirname "$OUTPUT")"
cp -R "$APP" "$WORK/Payload/SouthernCross.app"
(cd "$WORK" && /usr/bin/zip -qry "$OUTPUT" Payload)
printf 'Created unsigned IPA: %s\n' "$OUTPUT"
