#!/bin/sh
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$HERE/tools/env.sh"
cd "$HERE"
ROM=${1:-build/toolchain-smoke/msx2-tile-sprite-visual-smoke.rom}
ROM=$(realpath "$ROM")
test -s "$ROM" || { echo "Missing MSX2 tile/sprite visual smoke ROM: $ROM" >&2; exit 2; }
mkdir -p build/screenshots
rm -f build/screenshots/msx2-tile-sprite-visual-smoke.png
timeout 30s xvfb-run -a "$OPENMSX_HOME/bin/openmsx" \
  -machine C-BIOS_MSX2_64K -cart "$ROM" \
  -script tests/vdp/capture_msx2_tile_sprite_visual_smoke.tcl \
  >build/openmsx_msx2_tile_sprite_visual_smoke.log 2>&1
test -s build/screenshots/msx2-tile-sprite-visual-smoke.png
file build/screenshots/msx2-tile-sprite-visual-smoke.png
