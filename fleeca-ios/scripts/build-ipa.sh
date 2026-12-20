#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUTPUT="${1:-$ROOT/build/Fleeca.ipa}"
DERIVED="$ROOT/build/DerivedData"

cd "$ROOT"

xcodebuild \
  -project Fleeca.xcodeproj \
  -scheme Fleeca \
  -configuration Release \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -derivedDataPath "$DERIVED" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  build

APP="$DERIVED/Build/Products/Release-iphoneos/Fleeca.app"
WORK="$(mktemp -d "${TMPDIR%/}/fleeca-ipa.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/Payload" "$(dirname "$OUTPUT")"
cp -R "$APP" "$WORK/Payload/Fleeca.app"
(cd "$WORK" && /usr/bin/zip -qry "$OUTPUT" Payload)
printf 'Created unsigned IPA: %s\n' "$OUTPUT"
