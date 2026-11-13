#!/bin/sh
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$HERE/tools/env.sh"
FAIL=0
check() {
  if "$@"; then :; else echo "FAIL: $*" >&2; FAIL=1; fi
}
echo "SMS2MSX root: $SMS2MSX_ROOT"
echo "z88dk: $Z88DK_HOME"
echo "openMSX: $OPENMSX_HOME"
echo "openMSX system data: $OPENMSX_SYSTEM_DATA"
echo "openMSX user data: $OPENMSX_USER_DATA"
check test -x "$Z88DK_HOME/bin/zcc"
check test -x "$Z88DK_HOME/bin/z88dk-z80asm"
check test -f "$ZCCCFG/msx.cfg"
check test -x "$OPENMSX_HOME/bin/openmsx"
check test -f "$OPENMSX_SYSTEM_DATA/machines/Philips_NMS_8250.xml"
check test -f "$OPENMSX_SYSTEM_DATA/machines/Sony_HB-F1.xml"
if [ "$FAIL" -ne 0 ]; then
  echo "Environment incomplete. Run environment/install-dependencies.sh, install-z88dk.sh and install-openmsx.sh." >&2
  exit 1
fi
zcc +msx -version 2>&1 | head -n 5 || true
"$OPENMSX_HOME/bin/openmsx" --version
echo "PASS: pinned SMS2MSX tool paths and machine profiles are available."
