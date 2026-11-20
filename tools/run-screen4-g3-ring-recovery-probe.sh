#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$ROOT/tools/env.sh"
cd "$ROOT"
mkdir -p build/screen4-g3-ring-recovery "$OPENMSX_USER_DATA/machines" "$OPENMSX_USER_DATA/systemroms"
cp tests/openmsx/machines/C-BIOS_MSX2_64K.xml "$OPENMSX_USER_DATA/machines/"
for rom in cbios_main_msx2.rom cbios_logo_msx2.rom cbios_sub.rom; do
  source_rom=$(find "$OPENMSX_HOME" -type f -name "$rom" -print -quit)
  test -n "$source_rom" || { echo "Missing C-BIOS ROM: $rom" >&2; exit 3; }
  cp "$source_rom" "$OPENMSX_USER_DATA/systemroms/$rom"
done
"$Z88DK_HOME/bin/zcc" +msx -subtype=rom2 -create-app \
  -I"$ROOT/games/PenguinLand/runtime" \
  -o build/screen4-g3-ring-recovery/recovery \
  tests/vdp/screen4_g3_ring_recovery_probe.c src/backend/msx2/vdp.c \
  games/PenguinLand/runtime/world_collision.c \
  games/PenguinLand/runtime/pnt_dirty_queue.c \
  games/PenguinLand/runtime/pnt_ring_recovery.c
ROM=build/screen4-g3-ring-recovery/recovery.rom
[ "$(wc -c < "$ROM" | tr -d ' ')" = 16384 ]
rm -f build/screen4-g3-ring-recovery/result.bin
timeout 23s env SDL_AUDIODRIVER=dummy xvfb-run -a \
 "$OPENMSX_HOME/bin/openmsx" -machine C-BIOS_MSX2_64K -cart "$ROM" \
 -script tests/vdp/capture_screen4_g3_ring_recovery_probe.tcl \
 >build/screen4-g3-ring-recovery/openmsx.log 2>&1
python3 - <<'PYVERIFY'
from pathlib import Path
r=Path('build/screen4-g3-ring-recovery/result.bin').read_bytes()
assert r == bytes((0xA5,0x5A,0,0,32,1,0,0,32,32,131,0,0xC8)),r.hex()
print('PASS: 32/32 recovered PNT rows, VR flag 32/32 after OTIR & SAT, zero readback errors, queue overflow cleared')
PYVERIFY
sha256sum "$ROM" build/screen4-g3-ring-recovery/result.bin
