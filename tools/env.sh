#!/bin/sh
# Source this file; paths are derived from the checkout, not the caller's CWD.
_SMS2MSX_ENV_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE:-$0}")" 2>/dev/null && pwd)
_SMS2MSX_ROOT=$(CDPATH= cd -- "$_SMS2MSX_ENV_DIR/.." && pwd)

export SMS2MSX_ROOT="${SMS2MSX_ROOT:-$_SMS2MSX_ROOT}"
export SMS2MSX_TOOLS_ROOT="${SMS2MSX_TOOLS_ROOT:-$SMS2MSX_ROOT/.tools}"
export Z88DK_HOME="${Z88DK_HOME:-$SMS2MSX_TOOLS_ROOT/z88dk-2.5}"
export ZCCCFG="${ZCCCFG:-$Z88DK_HOME/lib/config}"
export OPENMSX_HOME="${OPENMSX_HOME:-$SMS2MSX_TOOLS_ROOT/openmsx-21.0}"
export OPENMSX_SYSTEM_DATA="${OPENMSX_SYSTEM_DATA:-$OPENMSX_HOME/share}"
export OPENMSX_USER_DATA="${OPENMSX_USER_DATA:-$SMS2MSX_TOOLS_ROOT/openmsx-user}"
export PATH="$Z88DK_HOME/bin:$OPENMSX_HOME/bin:$PATH"
