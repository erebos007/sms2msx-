#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$ROOT/tools/env.sh"
cd "$ROOT"
mkdir -p build/screen4-g3-frame-scheduler "$OPENMSX_USER_DATA/machines" "$OPENMSX_USER_DATA/systemroms"
cp tests/openmsx/machines/C-BIOS_MSX2_64K.xml "$OPENMSX_USER_DATA/machines/"
for rom in cbios_main_msx2.rom cbios_logo_msx2.rom cbios_sub.rom; do
  source_rom=$(find "$OPENMSX_HOME" -type f -name "$rom" -print -quit)
  test -n "$source_rom" || { echo "Missing C-BIOS ROM: $rom" >&2; exit 3; }
  cp "$source_rom" "$OPENMSX_USER_DATA/systemroms/$rom"
done
"$Z88DK_HOME/bin/zcc" +msx -subtype=rom2 -create-app \
  -I"$ROOT/games/PenguinLand/runtime" \
  -o build/screen4-g3-frame-scheduler/scheduler \
  tests/vdp/screen4_g3_frame_scheduler_probe.c src/backend/msx2/vdp.c \
  games/PenguinLand/runtime/world_collision.c \
  games/PenguinLand/runtime/pnt_dirty_queue.c \
  games/PenguinLand/runtime/pnt_ring_recovery.c \
  games/PenguinLand/runtime/pnt_frame_scheduler.c
ROM=build/screen4-g3-frame-scheduler/scheduler.rom
[ "$(wc -c < "$ROM" | tr -d ' ')" = 16384 ]
rm -f build/screen4-g3-frame-scheduler/result.bin
timeout 24s env SDL_AUDIODRIVER=dummy xvfb-run -a \
 "$OPENMSX_HOME/bin/openmsx" -machine C-BIOS_MSX2_64K -cart "$ROM" \
 -script tests/vdp/capture_screen4_g3_frame_scheduler_probe.tcl \
 >build/screen4-g3-frame-scheduler/openmsx.log 2>&1
python3 - <<'PYVERIFY'
from pathlib import Path
r=Path('build/screen4-g3-frame-scheduler/result.bin').read_bytes()
expected=bytes((0xA5,0x5A,0,0,1,32,2,1,35,35,0,0,134,0xC9,0,0,32,0x55))
assert r==expected,(r.hex(),expected.hex())
print('PASS: one streamed row, two dirty PNT writes, 32-row recovery, 35/35 VBlank & SAT, full ring readback')
PYVERIFY
sha256sum "$ROM" build/screen4-g3-frame-scheduler/result.bin
