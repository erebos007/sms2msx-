#!/bin/sh
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
echo "1/4: Install Debian/Ubuntu system dependencies (requires root)."
if [ "$(id -u)" -ne 0 ]; then
  echo "Run: sudo sh environment/install-dependencies.sh" >&2
  exit 1
fi
sh "$HERE/environment/install-dependencies.sh"
echo "2/4: Install pinned z88dk 2.5 (downloads the verified source archive if not cached)."
sh "$HERE/environment/install-z88dk.sh"
echo "3/4: Install pinned openMSX 21.0."
sh "$HERE/environment/install-openmsx.sh"
echo "4/4: Verify."
sh "$HERE/environment/verify-environment.sh"
