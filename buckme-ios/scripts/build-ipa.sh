#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUTPUT="${1:-$ROOT/build/BuckMe.ipa}"
DERIVED="$ROOT/build/DerivedData"

cd "$ROOT"

xcodebuild \
  -project BuckMe.xcodeproj \
  -scheme BuckMe \
  -configuration Release \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -derivedDataPath "$DERIVED" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  build

APP="$DERIVED/Build/Products/Release-iphoneos/BuckMe.app"
WORK="$(mktemp -d "${TMPDIR%/}/buckme-ipa.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/Payload" "$(dirname "$OUTPUT")"
cp -R "$APP" "$WORK/Payload/BuckMe.app"
(cd "$WORK" && /usr/bin/zip -qry "$OUTPUT" Payload)
printf 'Created unsigned IPA: %s\n' "$OUTPUT"
