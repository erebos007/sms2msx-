#!/bin/sh
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$HERE/tools/env.sh"
VERSION=21.0
ASSET="openmsx-21.0-linux-x86_64-bin.zip"
URL="https://github.com/openMSX/openMSX/releases/download/RELEASE_21_0/$ASSET"
EXPECTED_SHA256="53cc1e9dc3a97b0ff56d1a1572b3ffdbba4fcaee3eb78c4391b9b1443f92284a"
CACHE_DIR="${SMS2MSX_CACHE_DIR:-$HERE/environment/cache}"
ARCHIVE="${OPENMSX_ARCHIVE:-$CACHE_DIR/$ASSET}"
DEST="$OPENMSX_HOME"
mkdir -p "$CACHE_DIR"
if [ ! -f "$ARCHIVE" ]; then
  command -v curl >/dev/null 2>&1 || { echo "curl is required" >&2; exit 1; }
  curl --fail --location --retry 3 "$URL" --output "$ARCHIVE"
fi
ACTUAL=$(sha256sum "$ARCHIVE" | awk '{print $1}')
if [ "$ACTUAL" != "$EXPECTED_SHA256" ]; then
  rm -f "$ARCHIVE"
  echo "openMSX archive checksum mismatch: $ACTUAL" >&2
  exit 3
fi
if [ -x "$DEST/bin/openmsx" ] && "$DEST/bin/openmsx" --version 2>&1 | grep -q "21.0"; then
  echo "openMSX 21.0 already installed at $DEST"
  exit 0
fi
mkdir -p "$DEST"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT HUP INT TERM
unzip -q "$ARCHIVE" -d "$TMP"
BIN=$(find "$TMP" -type f -name openmsx -perm -u+x | head -n 1)
if [ -z "$BIN" ]; then
  echo "openMSX executable not found in release archive." >&2
  exit 4
fi
ROOT=$(dirname "$(dirname "$BIN")")
cp -a "$ROOT/." "$DEST/"
mkdir -p "$OPENMSX_USER_DATA"
test -x "$DEST/bin/openmsx"
test -d "$DEST/share"
echo "openMSX 21.0 installed at $DEST"
echo "ROM images are not included; restore legally obtained BIOS files into:"
echo "  $OPENMSX_USER_DATA/systemroms"
