#!/bin/sh
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$HERE/tools/env.sh"
CACHE_DIR="${SMS2MSX_CACHE_DIR:-$HERE/environment/cache}"
ASSET="z88dk-src-2.5.tgz"
ASSET_API_URL="https://api.github.com/repos/erebos007/sms2msx-/releases/assets/744732878"
ARCHIVE="${Z88DK_ARCHIVE:-$CACHE_DIR/$ASSET}"
mkdir -p "$CACHE_DIR"
EXPECTED_SHA256="2f82eb4f71d27528f3b1902046bac2f77e7326b4a2d836febe284d32a4ec31f9"
DEST="$Z88DK_HOME"

if [ ! -f "$ARCHIVE" ]; then
  command -v curl >/dev/null 2>&1 || { echo "curl is required to retrieve z88dk" >&2; exit 1; }
  echo "Downloading pinned z88dk 2.5 source archive..."
  if [ -n "${GH_TOKEN:-${GITHUB_TOKEN:-}}" ]; then
    curl --fail --location --retry 3 -H "Authorization: Bearer ${GH_TOKEN:-$GITHUB_TOKEN}" -H "Accept: application/octet-stream" -H "X-GitHub-Api-Version: 2022-11-28" "$ASSET_API_URL" --output "$ARCHIVE"
  else
    echo "A GitHub token is required to download this private Release asset." >&2
    exit 2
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
ROOT=$(find "$TMP" -mindepth 1 -maxdepth 2 -type f -name build.sh -printf '%h\n' | head -n 1)
if [ -z "$ROOT" ]; then
  echo "Could not locate z88dk build.sh in archive." >&2
  exit 4
fi
(
  cd "$ROOT"
  # z88dk uses GNU make `ifdef BUILD_SDCC`; even BUILD_SDCC=0 enables SDCC.
  # Leave it undefined: SMS2MSX uses z88dk's native sccz80 compiler.
  unset BUILD_SDCC BUILD_SDCC_HTTP
  ./build.sh
)
mkdir -p "$DEST"
cp -a "$ROOT/." "$DEST/"
test -x "$DEST/bin/zcc"
test -f "$DEST/lib/config/msx.cfg"
echo "z88dk 2.5 installed at $DEST"
