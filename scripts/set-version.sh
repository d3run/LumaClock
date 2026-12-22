#!/usr/bin/env bash
# LumaClock ships two implementations under one version number: the Tauri build
# at the repository root and the native Swift build in swift/. This script bumps
# every manifest to the same version, or verifies that they already agree.
#
#   scripts/set-version.sh 2.0.2     # bump all manifests
#   scripts/set-version.sh --check   # exit 1 if any manifest disagrees
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

# Files that carry the shared version.
CARGO_LOCKS=("src-tauri/Cargo.lock")
[[ -f "crates/lumaclock-core/Cargo.lock" ]] && CARGO_LOCKS+=("crates/lumaclock-core/Cargo.lock")

current_versions() {
  perl -ne 'if (/"version":\s*"([^"]+)"/) { print "$1\n"; exit }' package.json
  perl -ne 'if ($. <= 12 && /^\s*"version":\s*"([^"]+)"/) { print "$1\n" }' package-lock.json
  perl -ne 'if (/^version = "([^"]+)"/) { print "$1\n"; exit }' src-tauri/Cargo.toml
  perl -ne 'if (/^version = "([^"]+)"/) { print "$1\n"; exit }' crates/lumaclock-core/Cargo.toml
  perl -ne 'if (/"version":\s*"([^"]+)"/) { print "$1\n"; exit }' src-tauri/tauri.conf.json
  perl -0777 -ne 'if (/<key>CFBundleShortVersionString<\/key>\s*<string>([^<]+)<\/string>/) { print "$1\n" }' swift/Resources/Info.plist
  perl -ne 'if (/fallbackVersion = "([^"]+)"/) { print "$1\n"; exit }' swift/Sources/LumaClockKit/Models/AppInfo.swift
  for lock in "${CARGO_LOCKS[@]}"; do
    perl -0777 -ne '
      while (/name = "(lumaclock(?:-core)?)"\nversion = "([^"]+)"/g) { print "$2\n" }
    ' "$lock"
  done
}

if [[ "${1:-}" == "--check" ]]; then
  mapfile -t versions < <(current_versions)
  if [[ ${#versions[@]} -eq 0 ]]; then
    echo "error: no version manifests found" >&2
    exit 1
  fi
  expected="${versions[0]}"
  mismatch=0
  for version in "${versions[@]}"; do
    if [[ "$version" != "$expected" ]]; then
      mismatch=1
    fi
  done
  if [[ "$mismatch" -ne 0 || "${#versions[@]}" -lt 9 ]]; then
    echo "error: version manifests disagree: ${versions[*]}" >&2
    exit 1
  fi
  echo "Version manifests agree: ${expected} (${#versions[@]} entries)"
  exit 0
fi

VERSION="${1:-}"
if [[ -z "$VERSION" || ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$ ]]; then
  echo "usage: $0 <major.minor.patch[-prerelease]> | --check" >&2
  exit 1
fi
export V="$VERSION"

perl -pi -e 'if (!$done && s/("version":\s*")[^"]+(")/${1}$ENV{V}${2}/) { $done = 1 }' package.json
perl -pi -e 'if ($. <= 12) { s/^(\s*"version":\s*")[^"]+(")/${1}$ENV{V}${2}/ }' package-lock.json
perl -pi -e 'if (!$done && s/("version":\s*")[^"]+(")/${1}$ENV{V}${2}/) { $done = 1 }' src-tauri/tauri.conf.json
for manifest in src-tauri/Cargo.toml crates/lumaclock-core/Cargo.toml; do
  perl -pi -e 'if (!$done && s/^version = "[^"]+"$/version = "$ENV{V}"/) { $done = 1 }' "$manifest"
done
perl -0777 -pi -e 's/(<key>CFBundleShortVersionString<\/key>\s*<string>)[^<]+(<\/string>)/${1}$ENV{V}${2}/' swift/Resources/Info.plist
perl -pi -e 's/(fallbackVersion = ")[^"]+(")/${1}$ENV{V}${2}/' swift/Sources/LumaClockKit/Models/AppInfo.swift
for lock in "${CARGO_LOCKS[@]}"; do
  perl -0777 -pi -e '
    s/(name = "lumaclock"\nversion = ")[^"]+(")/${1}$ENV{V}${2}/g;
    s/(name = "lumaclock-core"\nversion = ")[^"]+(")/${1}$ENV{V}${2}/g;
  ' "$lock"
done

echo "Set version to ${VERSION}"
scripts/set-version.sh --check
