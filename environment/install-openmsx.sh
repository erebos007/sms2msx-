#!/bin/sh
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$HERE/tools/env.sh"
ASSET="openmsx-22.0-linux-x86_64-bin.zip"
OFFICIAL_URL="https://github.com/openMSX/openMSX/releases/download/RELEASE_22_0/$ASSET"
EXPECTED_SHA256="25b3ac129a98dc522537100b188f4cea6d494195ce40c9b4321636458e36c26e"
CACHE_DIR="${SMS2MSX_CACHE_DIR:-$HERE/environment/cache}"
ARCHIVE="${OPENMSX_ARCHIVE:-$CACHE_DIR/$ASSET}"
DEST="$OPENMSX_HOME"

if [ -x "$DEST/bin/openmsx" ] && "$DEST/bin/openmsx" --version 2>&1 | grep -q "openMSX 22.0"; then
  echo "openMSX 22.0 already installed at $DEST"
  exit 0
fi

mkdir -p "$CACHE_DIR"
if [ ! -f "$ARCHIVE" ]; then
  command -v curl >/dev/null 2>&1 || { echo "curl is required" >&2; exit 1; }
  echo "Downloading official openMSX 22.0 Linux x86-64 binary..."
  curl --fail --location --retry 3 "$OFFICIAL_URL" --output "$ARCHIVE"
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

# Release archives may contain a versioned top-level directory.
OPENMSX_BIN=$(find "$TMP" -type f -path '*/bin/openmsx' -perm /111 -print -quit)
if [ -z "$OPENMSX_BIN" ]; then
  echo "Could not locate executable bin/openmsx in archive. Archive contents:" >&2
  find "$TMP" -maxdepth 4 -print >&2
  exit 4
fi
OPENMSX_ROOT=${OPENMSX_BIN%/bin/openmsx}
echo "Detected openMSX archive root: $OPENMSX_ROOT"
cp -a "$OPENMSX_ROOT/." "$DEST/"
mkdir -p "$OPENMSX_USER_DATA"
test -x "$DEST/bin/openmsx"
test -d "$DEST/share"

echo "openMSX 22.0 installed at $DEST"
echo "Host C library:"
ldd --version | head -n 1
echo "Runtime shared-library resolution:"
ldd "$DEST/bin/openmsx"
"$DEST/bin/openmsx" --version
