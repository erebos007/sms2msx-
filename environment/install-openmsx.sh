#!/bin/sh
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$HERE/tools/env.sh"
ASSET="openmsx-21.0-linux-x86_64-bin.zip"
ASSET_API_URL="https://api.github.com/repos/erebos007/sms2msx-/releases/assets/744735483"
OFFICIAL_URL="https://github.com/openMSX/openMSX/releases/download/RELEASE_21_0/$ASSET"
EXPECTED_SHA256="53cc1e9dc3a97b0ff56d1a1572b3ffdbba4fcaee3eb78c4391b9b1443f92284a"
CACHE_DIR="${SMS2MSX_CACHE_DIR:-$HERE/environment/cache}"
ARCHIVE="${OPENMSX_ARCHIVE:-$CACHE_DIR/$ASSET}"
DEST="$OPENMSX_HOME"
if [ -x "$DEST/bin/openmsx" ] && "$DEST/bin/openmsx" --version 2>&1 | grep -q "openMSX 21.0"; then
  echo "openMSX 21.0 already installed at $DEST"
  exit 0
fi
mkdir -p "$CACHE_DIR"
if [ ! -f "$ARCHIVE" ]; then
  command -v curl >/dev/null 2>&1 || { echo "curl is required" >&2; exit 1; }
  echo "Downloading pinned openMSX 21.0 archive..."
  if [ -n "${GH_TOKEN:-${GITHUB_TOKEN:-}}" ]; then
    MIRROR_OK=0
    curl --fail --location --retry 2 -H "Authorization: Bearer ${GH_TOKEN:-$GITHUB_TOKEN}" -H "Accept: application/octet-stream" -H "X-GitHub-Api-Version: 2022-11-28" "$ASSET_API_URL" --output "$ARCHIVE" && MIRROR_OK=1 || true
  else
    MIRROR_OK=0
    curl --fail --location --retry 2 "$ASSET_API_URL" --output "$ARCHIVE" && MIRROR_OK=1 || true
  fi
  if [ "$MIRROR_OK" -ne 1 ]; then
    rm -f "$ARCHIVE"
    echo "Project mirror unavailable; trying official openMSX release..."
    curl --fail --location --retry 3 "$OFFICIAL_URL" --output "$ARCHIVE"
  fi
fi
ACTUAL=$(sha256sum "$ARCHIVE" | awk '{print $1}')
if [ "$ACTUAL" != "$EXPECTED_SHA256" ]; then
  rm -f "$ARCHIVE"
  echo "openMSX archive checksum mismatch: $ACTUAL" >&2
  exit 3
fi
mkdir -p "$DEST"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT HUP INT TERM
unzip -q "$ARCHIVE" -d "$TMP"
test -x "$TMP/bin/openmsx"
cp -a "$TMP/." "$DEST/"
mkdir -p "$OPENMSX_USER_DATA"
test -x "$DEST/bin/openmsx"
test -d "$DEST/share"
echo "openMSX 21.0 installed at $DEST"
