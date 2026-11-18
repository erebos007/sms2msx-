#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
SYSTEM_DEPS=0
for arg in "$@"; do case "$arg" in --system-deps) SYSTEM_DEPS=1 ;; -h|--help) echo "Usage: sh devlab/bootstrap.sh [--system-deps]"; exit 0 ;; *) echo "Unknown argument: $arg" >&2; exit 2 ;; esac; done
if [ "$SYSTEM_DEPS" -eq 1 ]; then [ "$(id -u)" -eq 0 ] || { echo "Run with sudo." >&2; exit 1; }; sh "$ROOT/environment/install-dependencies.sh"; fi
sh "$ROOT/environment/install-z88dk.sh"
sh "$ROOT/environment/install-openmsx.sh"
sh "$ROOT/environment/install-gearsystem.sh"
sh "$ROOT/devlab/doctor.sh"
