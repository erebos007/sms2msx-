#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$ROOT/tools/env.sh"
cd "$ROOT"
mkdir -p build/runtime-kernel-smoke "$OPENMSX_USER_DATA/machines" "$OPENMSX_USER_DATA/systemroms"
cp tests/openmsx/machines/C-BIOS_MSX2_64K.xml "$OPENMSX_USER_DATA/machines/"
for rom in cbios_main_msx2.rom cbios_logo_msx2.rom cbios_sub.rom; do
  source_rom=$(find "$OPENMSX_HOME" -type f -name "$rom" -print -quit)
  test -n "$source_rom" || { echo "Missing C-BIOS ROM: $rom" >&2; exit 3; }
  cp "$source_rom" "$OPENMSX_USER_DATA/systemroms/$rom"
done
"$Z88DK_HOME/bin/zcc" +msx -subtype=rom2 -create-app \
 -I"$ROOT/games/PenguinLand/runtime" -o build/runtime-kernel-smoke/smoke \
 tests/vdp/penguinland_runtime_kernel_smoke.c \
 games/PenguinLand/runtime/actor_sim.c \
 games/PenguinLand/runtime/world_collision.c \
 games/PenguinLand/runtime/cameel_timer.c \
 games/PenguinLand/runtime/actor_pair.c \
 games/PenguinLand/runtime/pnt_dirty_queue.c
[ "$(wc -c < build/runtime-kernel-smoke/smoke.rom | tr -d ' ')" = 16384 ]
rm -f build/runtime-kernel-smoke/result.bin
timeout 12s env SDL_AUDIODRIVER=dummy xvfb-run -a \
 "$OPENMSX_HOME/bin/openmsx" -machine C-BIOS_MSX2_64K \
 -cart build/runtime-kernel-smoke/smoke.rom \
 -script tests/vdp/capture_penguinland_runtime_kernel_smoke.tcl \
 > build/runtime-kernel-smoke/openmsx.log 2>&1
python3 - <<'PYVERIFY'
from pathlib import Path
r=Path('build/runtime-kernel-smoke/result.bin').read_bytes()
assert r == bytes((17,1,0,255,7,1,1,0x35,0xDF,0x82,0,1,1,1,0xDF,0x82,0x2A,0)), f'Runtime kernel ROM mismatch: {r.hex()}'
print('PASS: MSX ROM2 actor + world collision + Cameel timer, 18-byte result exact')
PYVERIFY
sha256sum build/runtime-kernel-smoke/smoke.rom build/runtime-kernel-smoke/result.bin
