#!/bin/sh
# Source from the repository root, or let project scripts set SMS2MSX_ROOT.
if [ -z "${SMS2MSX_ROOT:-}" ]; then
  case "$(basename -- "${BASH_SOURCE:-$0}")" in
    env.sh)
      _SMS2MSX_ENV_FILE="${BASH_SOURCE:-$0}"
      _SMS2MSX_ENV_DIR=$(CDPATH= cd -- "$(dirname -- "$_SMS2MSX_ENV_FILE")" && pwd)
      _SMS2MSX_ROOT=$(CDPATH= cd -- "$_SMS2MSX_ENV_DIR/.." && pwd)
      ;;
    sh|bash|dash|zsh)
      _SMS2MSX_ROOT=$PWD
      ;;
    *)
      _SMS2MSX_CALLER_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
      _SMS2MSX_ROOT=$(CDPATH= cd -- "$_SMS2MSX_CALLER_DIR/.." && pwd)
      ;;
  esac
  export SMS2MSX_ROOT="$_SMS2MSX_ROOT"
fi
export SMS2MSX_TOOLS_ROOT="${SMS2MSX_TOOLS_ROOT:-$SMS2MSX_ROOT/.tools}"
export Z88DK_HOME="${Z88DK_HOME:-$SMS2MSX_TOOLS_ROOT/z88dk-2.5}"
export ZCCCFG="${ZCCCFG:-$Z88DK_HOME/lib/config}"
export OPENMSX_HOME="${OPENMSX_HOME:-$SMS2MSX_TOOLS_ROOT/openmsx-22.0}"
export OPENMSX_SYSTEM_DATA="${OPENMSX_SYSTEM_DATA:-$OPENMSX_HOME/share}"
export OPENMSX_USER_DATA="${OPENMSX_USER_DATA:-$SMS2MSX_TOOLS_ROOT/openmsx-user}"
export PATH="$Z88DK_HOME/bin:$OPENMSX_HOME/bin:$PATH"
