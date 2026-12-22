#!/bin/bash
# Build and sign a Southern Cross store card .pkpass on a Mac.
# Usage:
#   ./tools/make-pass.sh path/to/pass.p12 p12-password PASS_TYPE_ID TEAM_ID [output.pkpass]
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
P12="${1:-}"
PASSWORD="${2:-}"
PASS_TYPE="${3:-pass.com.dylanlang.southerncross}"
TEAM_ID="${4:-}"
OUTPUT="${5:-$ROOT/tools/pass-out/SouthernCross.pkpass}"
WWDR="$ROOT/SouthernCross/Resources/AppleWWDRCAG4.cer"

if [[ -z "$P12" || -z "$PASSWORD" || -z "$TEAM_ID" ]]; then
  echo "Usage: $0 path/to/pass.p12 p12-password PASS_TYPE_ID TEAM_ID [output.pkpass]"
  exit 1
fi

WORK="$(mktemp -d "${TMPDIR%/}/scb-pass.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
PASS_DIR="$WORK/pass"
mkdir -p "$PASS_DIR" "$(dirname "$OUTPUT")"

python3 - "$PASS_DIR" "$PASS_TYPE" "$TEAM_ID" <<'PY'
import json, os, sys
from pathlib import Path
try:
    from PIL import Image, ImageDraw, ImageFont
except ImportError:
    Image = None

out, pass_type, team = sys.argv[1], sys.argv[2], sys.argv[3]
pass_json = {
    "formatVersion": 1,
    "passTypeIdentifier": pass_type,
    "serialNumber": "20441827",
    "teamIdentifier": team,
    "organizationName": "Southern Cross Bank",
    "description": "Southern Cross Card",
    "logoText": "Southern Cross",
    "foregroundColor": "rgb(244, 232, 196)",
    "backgroundColor": "rgb(10, 28, 58)",
    "labelColor": "rgb(212, 175, 86)",
    "locations": [
        {"latitude": -28.7744, "longitude": 114.6089, "relevantText": "Geraldton Marine Terrace"},
        {"latitude": -31.9535, "longitude": 115.8570, "relevantText": "Perth St Georges Terrace"}
    ],
    "barcode": {
        "format": "PKBarcodeFormatQR",
        "message": "SCB:980441:20441827",
        "messageEncoding": "iso-8859-1",
        "altText": "980-441 20441827"
    },
    "storeCard": {
        "headerFields": [{"key": "balance", "label": "EVERYDAY", "value": "$12,840.55"}],
        "primaryFields": [{"key": "holder", "label": "CARDHOLDER", "value": "Dylan Lang"}],
        "secondaryFields": [
            {"key": "last4", "label": "CARD", "value": "···· 4419"},
            {"key": "expiry", "label": "EXPIRES", "value": "09/29"}
        ],
        "backFields": [
            {"key": "account", "label": "Account", "value": "980-441  20441827"},
            {"key": "branch", "label": "Home branch", "value": "Geraldton Marine Terrace"},
            {"key": "payid", "label": "PayID", "value": "dylan.lang@southerncross.bank"}
        ]
    }
}
Path(out, "pass.json").write_text(json.dumps(pass_json, indent=2))

def paint(path, size):
    if Image is None:
        # 1x1 navy PNG fallback if Pillow is missing
        Path(path).write_bytes(bytes.fromhex(
            "89504e470d0a1a0a0000000d49484452000000010000000108020000009001782e"
            "0000000c4944415408d763606060000000040001f61738550000000049454e44ae426082"
        ))
        return
    img = Image.new("RGB", size, (10, 28, 58))
    draw = ImageDraw.Draw(img)
    cx, cy, r = size[0] * 0.5, size[1] * 0.5, min(size) * 0.28
    stars = [(0.50, 0.18), (0.22, 0.48), (0.80, 0.52), (0.50, 0.82), (0.64, 0.64)]
    for x, y in stars:
        px, py = size[0] * x, size[1] * y
        s = r * 0.22
        draw.polygon([(px, py - s), (px + s * 0.35, py), (px, py + s), (px - s * 0.35, py)], fill=(242, 214, 138))
    img.save(path)

paint(os.path.join(out, "icon.png"), (29, 29))
paint(os.path.join(out, "icon@2x.png"), (58, 58))
paint(os.path.join(out, "icon@3x.png"), (87, 87))
paint(os.path.join(out, "logo.png"), (160, 50))
paint(os.path.join(out, "logo@2x.png"), (320, 100))
paint(os.path.join(out, "strip.png"), (375, 123))
paint(os.path.join(out, "strip@2x.png"), (750, 246))
PY

# Manifest of SHA1 hashes
python3 - "$PASS_DIR" <<'PY'
import hashlib, json, os, sys
root = sys.argv[1]
manifest = {}
for dirpath, _, files in os.walk(root):
    for name in files:
        path = os.path.join(dirpath, name)
        rel = os.path.relpath(path, root)
        with open(path, "rb") as f:
            manifest[rel] = hashlib.sha1(f.read()).hexdigest()
with open(os.path.join(root, "manifest.json"), "w") as f:
    json.dump(manifest, f, indent=2, sort_keys=True)
PY

# Extract cert and key from the Pass Type ID .p12
openssl pkcs12 -in "$P12" -passin "pass:$PASSWORD" -nokeys -out "$WORK/passcert.pem" -legacy 2>/dev/null \
  || openssl pkcs12 -in "$P12" -passin "pass:$PASSWORD" -nokeys -out "$WORK/passcert.pem"
openssl pkcs12 -in "$P12" -passin "pass:$PASSWORD" -nocerts -nodes -out "$WORK/passkey.pem" -legacy 2>/dev/null \
  || openssl pkcs12 -in "$P12" -passin "pass:$PASSWORD" -nocerts -nodes -out "$WORK/passkey.pem"
openssl x509 -inform DER -in "$WWDR" -out "$WORK/wwdr.pem"

openssl smime -binary -sign \
  -certfile "$WORK/wwdr.pem" \
  -signer "$WORK/passcert.pem" \
  -inkey "$WORK/passkey.pem" \
  -in "$PASS_DIR/manifest.json" \
  -out "$PASS_DIR/signature" \
  -outform DER

(cd "$PASS_DIR" && zip -qry "$OUTPUT" .)
echo "Wrote $OUTPUT"
