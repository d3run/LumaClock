#!/bin/zsh
# Builds dist/LumaClock.app from the Swift package.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="LumaClock"
CONFIG="${CONFIG:-release}"
DIST="$ROOT/dist"
APP="$DIST/$APP_NAME.app"

cd "$ROOT"

echo "==> Building $APP_NAME ($CONFIG)"
swift build -c "$CONFIG" --disable-sandbox
BIN_DIR="$(swift build -c "$CONFIG" --disable-sandbox --show-bin-path)"
BIN="$BIN_DIR/$APP_NAME"
if [[ ! -x "$BIN" ]]; then
  echo "error: built binary not found at $BIN" >&2
  exit 1
fi

# The icon is rendered by the app itself, so refresh it when its sources changed.
NEEDS_ICON=0
[[ -f "$ROOT/Resources/AppIcon.icns" ]] || NEEDS_ICON=1
for src in \
  "$ROOT/Sources/LumaClockKit/Models/ClockBrandMark.swift" \
  "$ROOT/Sources/LumaClockKit/App/BrandIconRenderer.swift"; do
  if [[ "$src" -nt "$ROOT/Resources/AppIcon.icns" ]]; then
    NEEDS_ICON=1
  fi
done
if [[ "$NEEDS_ICON" == "1" ]]; then
  CONFIG="$CONFIG" "$ROOT/scripts/make_icon.sh"
fi

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/$APP_NAME"
cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"
cp "$ROOT/Resources/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
printf 'APPL????' > "$APP/Contents/PkgInfo"

# Ad-hoc signature: gives the bundle a stable identity for URL schemes, login items
# and saved window state on the local machine. Replace with a Developer ID for distribution.
echo "==> Signing (ad-hoc)"
codesign --force --deep --sign - "$APP" >/dev/null
codesign --verify --deep --strict "$APP"

echo "==> Built $APP"
echo "    Run with: open \"$APP\""
