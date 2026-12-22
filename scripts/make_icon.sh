#!/bin/zsh
# Regenerates Resources/icon_1024.png and Resources/AppIcon.icns from the app's own
# brand-mark renderer (Sources/LumaClockKit/App/BrandIconRenderer.swift).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PNG="$ROOT/Resources/icon_1024.png"
ICNS="$ROOT/Resources/AppIcon.icns"
CONFIG="${CONFIG:-release}"

cd "$ROOT"

echo "==> Building LumaClock ($CONFIG) to render the icon"
swift build -c "$CONFIG" --disable-sandbox >/dev/null
BIN_DIR="$(swift build -c "$CONFIG" --disable-sandbox --show-bin-path)"
"$BIN_DIR/LumaClock" --export-icon "$PNG"

TMP_DIR="$(mktemp -d)"
ICONSET="$TMP_DIR/AppIcon.iconset"
mkdir -p "$ICONSET"

sips -z 16 16 "$PNG" --out "$ICONSET/icon_16x16.png" >/dev/null
sips -z 32 32 "$PNG" --out "$ICONSET/icon_16x16@2x.png" >/dev/null
sips -z 32 32 "$PNG" --out "$ICONSET/icon_32x32.png" >/dev/null
sips -z 64 64 "$PNG" --out "$ICONSET/icon_32x32@2x.png" >/dev/null
sips -z 128 128 "$PNG" --out "$ICONSET/icon_128x128.png" >/dev/null
sips -z 256 256 "$PNG" --out "$ICONSET/icon_128x128@2x.png" >/dev/null
sips -z 256 256 "$PNG" --out "$ICONSET/icon_256x256.png" >/dev/null
sips -z 512 512 "$PNG" --out "$ICONSET/icon_256x256@2x.png" >/dev/null
sips -z 512 512 "$PNG" --out "$ICONSET/icon_512x512.png" >/dev/null
cp "$PNG" "$ICONSET/icon_512x512@2x.png"

iconutil -c icns "$ICONSET" -o "$ICNS"
rm -rf "$TMP_DIR"
echo "Wrote $ICNS"
