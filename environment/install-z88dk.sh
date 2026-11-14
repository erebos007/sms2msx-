#!/bin/sh
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$HERE/tools/env.sh"
CACHE_DIR="${SMS2MSX_CACHE_DIR:-$HERE/environment/cache}"
ASSET="z88dk-src-2.5.tgz"
ASSET_API_URL="https://api.github.com/repos/erebos007/sms2msx-/releases/assets/744732878"
ARCHIVE="${Z88DK_ARCHIVE:-$CACHE_DIR/$ASSET}"
EXPECTED_SHA256="2f82eb4f71d27528f3b1902046bac2f77e7326b4a2d836febe284d32a4ec31f9"
BOOST_VERSION="1.79.0"
BOOST_ARCHIVE="boost_1_79_0.tar.bz2"
BOOST_URL="https://archives.boost.io/release/1.79.0/source/$BOOST_ARCHIVE"
BOOST_SHA256="475d589d51a7f8b3ba2ba4eda022b170e562ca3b760ee922c146b6c65856ef39"
BOOST_ROOT="$HERE/.tools/boost-$BOOST_VERSION"
BOOST_CACHE="$CACHE_DIR/$BOOST_ARCHIVE"
DEST="$Z88DK_HOME"

if [ -x "$DEST/bin/zcc" ] && [ -f "$DEST/lib/config/msx.cfg" ]; then
  echo "z88dk already installed at $DEST"
  "$DEST/bin/zcc" +msx -version >/dev/null 2>&1 || true
  exit 0
fi

mkdir -p "$CACHE_DIR"
if [ ! -d "$BOOST_ROOT/boost" ]; then
  if [ ! -f "$BOOST_CACHE" ]; then
    echo "Downloading pinned Boost $BOOST_VERSION headers..."
    curl --fail --location --retry 3 "$BOOST_URL" --output "$BOOST_CACHE"
  fi
  ACTUAL_BOOST=$(sha256sum "$BOOST_CACHE" | awk '{print $1}')
  if [ "$ACTUAL_BOOST" != "$BOOST_SHA256" ]; then
    echo "Boost archive checksum mismatch: $ACTUAL_BOOST" >&2
    exit 5
  fi
  mkdir -p "$BOOST_ROOT"
  tar -xjf "$BOOST_CACHE" --strip-components=1 -C "$BOOST_ROOT"
fi
BOOST_HEADER_VERSION=$(awk '/#define BOOST_LIB_VERSION/ {gsub(/"/, "", $3); print $3}' "$BOOST_ROOT/boost/version.hpp")
if [ "$BOOST_HEADER_VERSION" != "1_79" ]; then
  echo "Expected Boost 1.79 headers, found: $BOOST_HEADER_VERSION" >&2
  exit 6
fi
# SDCC's Boost.Graph headers must precede Ubuntu 22.04's Boost 1.74 headers.
export CPATH="$BOOST_ROOT${CPATH:+:$CPATH}"
export CPLUS_INCLUDE_PATH="$BOOST_ROOT${CPLUS_INCLUDE_PATH:+:$CPLUS_INCLUDE_PATH}"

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
  export BUILD_SDCC=0
  ./build.sh
)
mkdir -p "$DEST"
cp -a "$ROOT/." "$DEST/"
test -x "$DEST/bin/zcc"
test -f "$DEST/lib/config/msx.cfg"
echo "z88dk 2.5 installed at $DEST"
