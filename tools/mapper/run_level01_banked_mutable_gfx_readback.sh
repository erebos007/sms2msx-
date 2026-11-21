#!/bin/sh
# Full G3 + mutable Level01 PNT + 720-frame dirty/recovery scheduler in 128KiB MegaROM.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
if [ -f "$ROOT/tools/env.sh" ]; then . "$ROOT/tools/env.sh"; fi
if [ ! -x "${Z88DK_HOME:-}/bin/zcc" ]; then Z88DK_HOME="$ROOT/.tools/build/z88dk-src/z88dk"; fi
if [ ! -x "${OPENMSX_HOME:-}/bin/openmsx" ]; then OPENMSX_HOME="$ROOT/.tools/openmsx-22.0"; fi
: "${Z88DK_HOME:?Must provide pinned z88dk 2.5}"
: "${OPENMSX_HOME:?Must provide openMSX 22.0}"
test -x "$Z88DK_HOME/bin/zcc" || { echo 'Missing zcc' >&2; exit 3; }
test -x "$OPENMSX_HOME/bin/openmsx" || { echo 'Missing openMSX' >&2; exit 3; }
export ZCCCFG="$Z88DK_HOME/lib/config" OPENMSX_SYSTEM_DATA="$OPENMSX_HOME/share"
export OPENMSX_USER_DATA="${OPENMSX_USER_DATA:-$ROOT/.tools/openmsx-user}"
PATH="$Z88DK_HOME/bin:$PATH"; export PATH
OUT="$ROOT/build/megarom-gfx"
ASSETS="$ROOT/build/screen4-assets"
mkdir -p "$OUT" "$ASSETS" "$OUT/sources" "$OPENMSX_USER_DATA/machines" "$OPENMSX_USER_DATA/systemroms"
cd "$ROOT"
python3 - <<'PYASSET'
from pathlib import Path
import base64,io,zipfile
z=zipfile.ZipFile(io.BytesIO(base64.b64decode(Path('games/PenguinLand/assets/Level1_V9938_runtime_assets_v1.zip.b64').read_bytes())))
Path('build/megarom-gfx/sources/level01_patterns_v9938_packed_90.bin').write_bytes(z.read('level01_patterns_v9938_packed_90.bin'))
Path('build/megarom-gfx/sources/level01_tilemap_v9938_compact.bin').write_bytes(z.read('level01_tilemap_v9938_compact.bin'))
Path('build/megarom-gfx/sources/level01_sms_cram.bin').write_bytes(base64.b64decode(Path('games/PenguinLand/assets/level01_sms_cram.bin.b64').read_bytes()))
PYASSET
python3 tools/extract/pack_level01_screen4_g3.py \
 --patterns "$OUT/sources/level01_patterns_v9938_packed_90.bin" \
 --tilemap "$OUT/sources/level01_tilemap_v9938_compact.bin" \
 --out-dir "$ASSETS" > "$OUT/asset-report.log"
python3 tools/extract/convert_sms_cram_to_v9938.py \
 --cram "$OUT/sources/level01_sms_cram.bin" \
 --out-bin "$ASSETS/level01_v9938_palette.bin" \
 --out-header "$ASSETS/level01_v9938_palette.h" > "$OUT/palette-report.log"
python3 tools/mapper/generate_level01_g3_mutable_bank3.py --assets "$ASSETS" \
 --out "$OUT/bank3.c" > "$OUT/bank3-asset-report.log"
for n in 1 2 4 5 6 7; do
 printf '#pragma bank %s\nunsigned char bank%s(void){return %s;}\n' "$n" "$n" "$n" > "$OUT/bank$n.c"
done
cp tests/openmsx/machines/C-BIOS_MSX2_64K.xml "$OPENMSX_USER_DATA/machines/"
for rom in cbios_main_msx2.rom cbios_logo_msx2.rom cbios_sub.rom; do
 source_rom=$(find "$OPENMSX_HOME/share" -type f -name "$rom" -print -quit)
 test -n "$source_rom" || { echo "Missing C-BIOS $rom" >&2; exit 3; }
 if [ "$source_rom" != "$OPENMSX_USER_DATA/systemroms/$rom" ]; then
  cp "$source_rom" "$OPENMSX_USER_DATA/systemroms/$rom"
 fi
done
for mapper in ASCII8 ASCII16; do
 case "$mapper" in ASCII8) short=ascii8;; ASCII16) short=ascii16;; esac
 "$Z88DK_HOME/bin/zcc" +msx -subtype=rom "-pragma-define:MAPPER_$mapper" -create-app -m \
  -I"$ASSETS" -I"$ROOT/games/PenguinLand/runtime" -o "$OUT/mutable_gfx_$short" \
  tests/vdp/screen4_g3_megarom_mutable_gfx_readback_probe.c src/backend/msx2/vdp.c \
  games/PenguinLand/runtime/world_collision.c \
  games/PenguinLand/runtime/pnt_dirty_queue.c \
  games/PenguinLand/runtime/pnt_ring_recovery.c \
  games/PenguinLand/runtime/pnt_frame_scheduler.c \
  "$OUT/bank3.c" "$OUT/bank1.c" "$OUT/bank2.c" \
  "$OUT/bank4.c" "$OUT/bank5.c" "$OUT/bank6.c" "$OUT/bank7.c" \
  > "$OUT/$short.build.log" 2>&1
 test "$(wc -c < "$OUT/mutable_gfx_$short.rom" | tr -d ' ')" = 131072
 rm -f "$OUT/gfx_audit_result.bin" "$OUT/gfx_audit_patterns.bin" "$OUT/gfx_audit_colors.bin"
 timeout 60s env SDL_AUDIODRIVER=dummy xvfb-run -a \
  "$OPENMSX_HOME/bin/openmsx" -machine C-BIOS_MSX2_64K \
  -cart "$OUT/mutable_gfx_$short.rom" -romtype "$mapper" \
  -script tests/vdp/capture_megarom_mutable_gfx_readback.tcl \
  > "$OUT/$short.openmsx.log" 2>&1
 cp "$OUT/gfx_audit_result.bin" "$OUT/mutable_gfx_$short.result.bin"
 cp "$OUT/gfx_audit_patterns.bin" "$OUT/mutable_gfx_$short.patterns.bin"
 cp "$OUT/gfx_audit_colors.bin" "$OUT/mutable_gfx_$short.colors.bin"
done
python3 - "$OUT" <<'PYVERIFY'
from pathlib import Path
import hashlib,sys
out=Path(sys.argv[1]); expected=bytes.fromhex('a55a0000b002d00256032015d002d0025600000070cb0000')+bytes(4)+bytes((0x7e,))
patterns=(Path('build/screen4-assets/screen4_g3_patterns.bin')).read_bytes()[:720]
colors=(Path('build/screen4-assets/screen4_g3_colors.bin')).read_bytes()[:720]
for kind in ('ascii8','ascii16'):
 rom=(out/f'mutable_gfx_{kind}.rom').read_bytes(); result=(out/f'mutable_gfx_{kind}.result.bin').read_bytes()
 assert len(rom)==131072 and rom[:2]==b'AB',(kind,'ROM/header')
 assert result==expected,(kind,'VDP result',result.hex(),expected.hex())
 for label,reference in (('patterns',patterns),('colors',colors)):
  image=(out/f'mutable_gfx_{kind}.{label}.bin').read_bytes()
  assert len(image)==8192,(kind,label,len(image))
  for sector in range(4):
   actual=image[sector*2048:sector*2048+720]
   assert actual==reference,(kind,label,sector,[(i,a,b) for i,(a,b) in enumerate(zip(actual,reference)) if a!=b][:8])
 print(f'PASS {kind}: 720 frames, 86 rows, 3 dirty transfers, 32 recovery rows, '
       '720/720 VBlank after PNT/SAT, 0/1024 ring, 0/5760 G3 VRAM discrepancies')
 print('ROM SHA256',hashlib.sha256(rom).hexdigest(),
       'capture SHA256',hashlib.sha256(result).hexdigest())
PYVERIFY
