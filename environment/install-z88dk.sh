#!/bin/sh
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$HERE/tools/env.sh"
CACHE_DIR="${SMS2MSX_CACHE_DIR:-$HERE/environment/cache}"
ASSET="z88dk-src-2.5.tgz"
URL="https://github.com/erebos007/sms2msx-/releases/download/environment-2026.11.13/$ASSET"
ARCHIVE="${Z88DK_ARCHIVE:-$CACHE_DIR/$ASSET}"
EXPECTED_SHA256="2f82eb4f71d27528f3b1902046bac2f77e7326b4a2d836febe284d32a4ec31f9"
DEST="$Z88DK_HOME"

if [ -x "$DEST/bin/zcc" ] && [ -f "$DEST/lib/config/msx.cfg" ]; then
  echo "z88dk already installed at $DEST"
  "$DEST/bin/zcc" +msx -version >/dev/null 2>&1 || true
  exit 0
fi

mkdir -p "$CACHE_DIR"
if [ ! -f "$ARCHIVE" ]; then
  command -v curl >/dev/null 2>&1 || { echo "curl is required to retrieve z88dk" >&2; exit 1; }
  echo "Downloading pinned z88dk 2.5 source archive..."
  if [ -n "${GH_TOKEN:-${GITHUB_TOKEN:-}}" ]; then
    curl --fail --location --retry 3 -H "Authorization: Bearer ${GH_TOKEN:-$GITHUB_TOKEN}" -H "Accept: application/octet-stream" "$URL" --output "$ARCHIVE"
  else
    echo "No GitHub token supplied; private Release downloads may return HTTP 404." >&2
    curl --fail --location --retry 3 "$URL" --output "$ARCHIVE"
  fi
fi

ACTUAL=$(sha256sum "$ARCHIVE" | awk '{print $1}')
if [ "$ACTUAL" != "$EXPECTED_SHA256" ]; then
  echo "z88dk archive checksum mismatch: $ACTUAL" >&2
  exit 3
fi

mkdir -p "$(dirname "$DEST")"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT HUP INT TERM
tar -xzf "$ARCHIVE" -C "$TMP"
ROOT=$(find "$TMP" -mindepth 1 -maxdepth 2 -type f -name build.sh -printf '%h\\n' | head -n 1)
if [ -z "$ROOT" ]; then
  echo "Could not locate z88dk build.sh in archive." >&2
  exit 4
fi
(
  cd "$ROOT"
  export BUILD_SDCC=0
  ./build.sh
)
mkdir -p "$DEST"
cp -a "$ROOT/." "$DEST/"
test -x "$DEST/bin/zcc"
test -f "$DEST/lib/config/msx.cfg"
echo "z88dk 2.5 installed at $DEST"
