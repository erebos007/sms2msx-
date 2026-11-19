#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$ROOT/tools/env.sh"
FAIL=0
check() {
  if "$@" >/dev/null 2>&1; then
    printf 'PASS: %s\n' "$*"
  else
    printf 'FAIL: %s\n' "$*" >&2
    FAIL=1
  fi
}
echo "SMS2MSX DevLab: $ROOT"
uname -srm
python3 --version
check "$Z88DK_HOME/bin/zcc" +msx -specs
check "$Z88DK_HOME/bin/z88dk-z80asm" -h
check "$OPENMSX_HOME/bin/openmsx" --version
GEARSYSTEM_HOME="${GEARSYSTEM_HOME:-$SMS2MSX_TOOLS_ROOT/gearsystem-3.9.25}"
if [ -x "$GEARSYSTEM_HOME/gearsystem" ]; then
  if command -v ldd >/dev/null 2>&1; then
    MISSING=$(ldd "$GEARSYSTEM_HOME/gearsystem" 2>&1 | grep 'not found' || true)
    if [ -n "$MISSING" ]; then
      printf 'FAIL: Gearsystem has unresolved shared libraries:\n%s\n' "$MISSING" >&2
      FAIL=1
    fi
  fi
  check "$GEARSYSTEM_HOME/gearsystem" --version
  check "$GEARSYSTEM_HOME/gearsystem" --help
else
  echo "FAIL: Gearsystem executable missing at $GEARSYSTEM_HOME" >&2
  FAIL=1
fi
[ "$FAIL" -eq 0 ] || { echo "DevLab incomplete; resolve the failures above." >&2; exit 1; }
echo "PASS: pinned DevLab tools are runnable."
