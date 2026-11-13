#!/bin/sh
# Override these paths when using a different local installation.
export Z88DK_HOME="${Z88DK_HOME:-/mnt/data/z88dk-install/z88dk}"
export ZCCCFG="${ZCCCFG:-$Z88DK_HOME/lib/config}"
export OPENMSX_SYSTEM_DATA="${OPENMSX_SYSTEM_DATA:-/mnt/data/openmsx21/share}"
export OPENMSX_USER_DATA="${OPENMSX_USER_DATA:-/mnt/data/openmsx-user}"
export PATH="$Z88DK_HOME/bin:/mnt/data/openmsx21/bin:$PATH"
