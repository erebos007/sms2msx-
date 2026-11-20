#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$ROOT/tools/env.sh"
cd "$ROOT"
OUT=build/screen4-g3-real-world-scheduler
mkdir -p "$OUT" "$OPENMSX_USER_DATA/machines" "$OPENMSX_USER_DATA/systemroms" build/assets build/screen4-assets
python3 - <<'PYASSET'
from pathlib import Path
import io,base64,zipfile
z=zipfile.ZipFile(io.BytesIO(base64.b64decode(Path('games/PenguinLand/assets/Level1_V9938_runtime_assets_v1.zip.b64').read_bytes())))
for name in ('level01_patterns_v9938_packed_90.bin','level01_tilemap_v9938_compact.bin'):
 Path('build/assets',name).write_bytes(z.read(name))
cram=Path('games/PenguinLand/assets/level01_sms_cram.bin')
if not cram.exists():
 cram.write_bytes(base64.b64decode(Path(str(cram)+'.b64').read_bytes()))
PYASSET
python3 tools/extract/pack_level01_screen4_g3.py \
  --patterns build/assets/level01_patterns_v9938_packed_90.bin \
  --tilemap build/assets/level01_tilemap_v9938_compact.bin \
  --out-dir build/screen4-assets > "$OUT/asset-report.log"
python3 tools/extract/convert_sms_cram_to_v9938.py \
  --cram games/PenguinLand/assets/level01_sms_cram.bin \
  --out-bin build/screen4-assets/level01_v9938_palette.bin \
  --out-header build/screen4-assets/level01_v9938_palette.h > "$OUT/palette-report.log"
"$Z88DK_HOME/bin/zcc" +msx -subtype=rom2 -create-app \
  -Ibuild/screen4-assets -Igames/PenguinLand/runtime \
  -o "$OUT/real-world" \
  tests/vdp/screen4_g3_real_world_scheduler_probe.c src/backend/msx2/vdp.c \
  games/PenguinLand/runtime/world_collision.c \
  games/PenguinLand/runtime/pnt_dirty_queue.c \
  games/PenguinLand/runtime/pnt_ring_recovery.c \
  games/PenguinLand/runtime/pnt_frame_scheduler.c
ROM="$OUT/real-world.rom"
test -s "$ROM"
test "$(wc -c < "$ROM" | tr -d ' ')" = 16384
cp tests/openmsx/machines/C-BIOS_MSX2_64K.xml "$OPENMSX_USER_DATA/machines/"
for rom in cbios_main_msx2.rom cbios_logo_msx2.rom cbios_sub.rom; do
  source_rom=$(find "$OPENMSX_HOME" -type f -name "$rom" -print -quit)
  test -n "$source_rom" || { echo "Missing C-BIOS ROM: $rom" >&2; exit 3; }
  cp "$source_rom" "$OPENMSX_USER_DATA/systemroms/$rom"
done
rm -f "$OUT/result.bin"
timeout 50s env SDL_AUDIODRIVER=dummy xvfb-run -a \
  "$OPENMSX_HOME/bin/openmsx" -machine C-BIOS_MSX2_64K -cart "$ROM" \
  -script tests/vdp/capture_screen4_g3_real_world_scheduler_probe.tcl \
  > "$OUT/openmsx.log" 2>&1
python3 - <<'PYVERIFY'
from pathlib import Path
p=Path('build/screen4-g3-real-world-scheduler/result.bin')
r=p.read_bytes()
expected=bytes((0xa5,0x5a,0,0,0xb0,2,0xd0,2,86,3,32,21,0xd0,2,0xd0,2,86,0,0,0,112,0xcb,0,0))
assert r==expected, f'actual={r.hex()}, expected={expected.hex()}'
print('PASS: real level01 688 scroll pixels / 720 frames, 86 streamed rows, 3 dirty writes, 32 recovery rows, 720/720 PNT+SAT VR checks, full ring exact')
PYVERIFY
sha256sum "$ROM" "$OUT/result.bin" build/screen4-assets/screen4_g3_pnt_world.bin
