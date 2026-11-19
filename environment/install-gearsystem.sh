#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$ROOT/tools/env.sh"
GEARSYSTEM_VERSION=${GEARSYSTEM_VERSION:-3.9.25}
GEARSYSTEM_ARCHIVE="Gearsystem-${GEARSYSTEM_VERSION}-desktop-ubuntu24.04-x64.zip"
GEARSYSTEM_URL="https://github.com/drhelius/Gearsystem/releases/download/${GEARSYSTEM_VERSION}/${GEARSYSTEM_ARCHIVE}"
GEARSYSTEM_SHA256="a9c28d2d556c94d653fff5adb289268490595e623f3fb6dd1b2b991fb885afe6"
GEARSYSTEM_HOME="${GEARSYSTEM_HOME:-$ROOT/.tools/gearsystem-${GEARSYSTEM_VERSION}}"
CACHE_DIR="${SMS2MSX_TOOLS_ROOT:-$ROOT/.tools}/cache"
ARCHIVE="$CACHE_DIR/$GEARSYSTEM_ARCHIVE"

mkdir -p "$CACHE_DIR" "$GEARSYSTEM_HOME"
if [ ! -s "$ARCHIVE" ]; then
  command -v curl >/dev/null 2>&1 || { echo "curl is required" >&2; exit 1; }
  curl -fL --retry 3 "$GEARSYSTEM_URL" -o "$ARCHIVE"
fi
printf '%s  %s\n' "$GEARSYSTEM_SHA256" "$ARCHIVE" | sha256sum -c -

TMP_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_DIR"' EXIT HUP INT TERM
unzip -q "$ARCHIVE" -d "$TMP_DIR"
EXECUTABLE=$(find "$TMP_DIR" -type f -iname 'gearsystem' -print -quit)
if [ -z "$EXECUTABLE" ]; then
  echo "Gearsystem executable not found; archive contents:" >&2
  find "$TMP_DIR" -maxdepth 5 -type f -printf '%M %p\\n' >&2
  exit 1
fi

# Preserve the complete release payload: MCP hardware resources, shaders and controller DB.
ARCHIVE_ROOT=${EXECUTABLE%/*}
cp -a "$ARCHIVE_ROOT/." "$GEARSYSTEM_HOME/"
chmod 755 "$GEARSYSTEM_HOME/gearsystem"

if command -v ldd >/dev/null 2>&1; then
  MISSING=$(ldd "$GEARSYSTEM_HOME/gearsystem" 2>&1 | grep 'not found' || true)
  if [ -n "$MISSING" ]; then
    echo "Gearsystem has unresolved shared libraries; install a compatible SDL3 runtime:" >&2
    printf '%s\n' "$MISSING" >&2
    exit 2
  fi
fi

"$GEARSYSTEM_HOME/gearsystem" --version
"$GEARSYSTEM_HOME/gearsystem" --help >/dev/null
printf 'GEARSYSTEM_HOME=%s\n' "$GEARSYSTEM_HOME"
