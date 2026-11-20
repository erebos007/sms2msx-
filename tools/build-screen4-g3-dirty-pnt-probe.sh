#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$ROOT/tools/env.sh"
cd "$ROOT"
sh tools/build-screen4-penguinland-tile-preview.sh >/dev/null
mkdir -p build/screen4-g3-dirty-pnt
"$Z88DK_HOME/bin/zcc" +msx -subtype=rom2 -create-app -Ibuild/screen4-assets -Igames/PenguinLand/runtime \
  -o build/screen4-g3-dirty-pnt/dirty-pnt \
  tests/vdp/screen4_g3_dirty_pnt_probe.c src/backend/msx2/vdp.c \
  games/PenguinLand/runtime/world_collision.c games/PenguinLand/runtime/pnt_dirty_queue.c
ROM=build/screen4-g3-dirty-pnt/dirty-pnt.rom
[ "$(wc -c < "$ROM" | tr -d ' ')" = 16384 ] || exit 1
sha256sum "$ROM"
