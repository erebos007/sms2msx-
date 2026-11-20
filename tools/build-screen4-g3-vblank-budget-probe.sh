#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$ROOT/tools/env.sh"
cd "$ROOT"
sh tools/build-screen4-penguinland-tile-preview.sh >/dev/null
mkdir -p build/screen4-g3-vblank-budget
"$Z88DK_HOME/bin/zcc" +msx -subtype=rom2 -create-app -Ibuild/screen4-assets \
  -o build/screen4-g3-vblank-budget/vblank-budget \
  tests/vdp/screen4_g3_vblank_budget_probe.c src/backend/msx2/vdp.c
ROM=build/screen4-g3-vblank-budget/vblank-budget.rom
[ "$(wc -c < "$ROM" | tr -d ' ')" = 16384 ] || exit 1
sha256sum "$ROM"
