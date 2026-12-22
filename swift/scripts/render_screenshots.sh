#!/bin/zsh
# Renders the English and Simplified Chinese settings screens into the repository docs/screenshots.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/dist/LumaClock.app"
OUT="$ROOT/../docs/screenshots"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

if [[ ! -x "$APP/Contents/MacOS/LumaClock" ]]; then
  "$ROOT/scripts/build_app.sh"
fi

echo "==> Rendering screenshots to $TMP"
LUMACLOCK_RENDER_ROOT_HEIGHT=1120 "$APP/Contents/MacOS/LumaClock" --render "$TMP" | grep -E "RENDERED|FAILED|DONE"

mkdir -p "$OUT"
save() {
  local source="$1" name="$2"
  sips -s format jpeg -s formatOptions 90 "$TMP/$source.png" --out "$OUT/$name.jpg" >/dev/null
  echo "    docs/screenshots/$name.jpg"
}

save en-dark-appearance       en-appearance-dark
save en-dark-typography       en-typography-dark
save en-dark-time             en-time-dark
save en-dark-general          en-general-dark
save en-light-appearance-ink  en-appearance-light
save en-dark-appearance-neon  en-appearance-neon
save zh-dark-appearance       zh-appearance-dark
save zh-dark-typography       zh-typography-dark
save zh-dark-time             zh-time-dark
save zh-dark-general          zh-general-dark
save zh-dark-appearance-ink   zh-appearance-ink

sips -z 512 512 "$ROOT/Resources/icon_1024.png" --out "$ROOT/../docs/icon.png" >/dev/null
echo "==> Wrote docs/icon.png and 11 screenshots"
