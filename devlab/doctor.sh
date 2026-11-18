#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$ROOT/tools/env.sh"
FAIL=0
check(){ if "$@"; then :; else echo "MISSING/FAIL: $*" >&2; FAIL=1; fi; }
echo "SMS2MSX DevLab: $ROOT"; uname -srm; python3 --version
check test -x "$Z88DK_HOME/bin/zcc"; check test -x "$Z88DK_HOME/bin/z88dk-z80asm"
[ ! -x "$Z88DK_HOME/bin/zcc" ] || "$Z88DK_HOME/bin/zcc" +msx -version 2>&1 | head -n 3 || true
check test -x "$OPENMSX_HOME/bin/openmsx"
[ ! -x "$OPENMSX_HOME/bin/openmsx" ] || "$OPENMSX_HOME/bin/openmsx" --version 2>&1 | head -n 2
GEARSYSTEM_HOME="${GEARSYSTEM_HOME:-$SMS2MSX_TOOLS_ROOT/gearsystem-3.9.25}"
check test -x "$GEARSYSTEM_HOME/gearsystem"
[ ! -x "$GEARSYSTEM_HOME/gearsystem" ] || "$GEARSYSTEM_HOME/gearsystem" --version 2>&1 | head -n 2 || true
[ "$FAIL" -eq 0 ] || { echo "DevLab incomplete; run sh devlab/bootstrap.sh" >&2; exit 1; }
echo "PASS: pinned DevLab executables present."
