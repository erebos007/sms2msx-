#!/bin/sh
# Source-derived full-screen G3 graphics + bank3 PNT streaming, 128 KiB ASCII8/ASCII16.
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
python3 tools/mapper/generate_level01_g3_bank3.py --assets "$ASSETS" \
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
  -I"$ASSETS" -o "$OUT/gfx_$short" \
  tests/vdp/screen4_g3_megarom_gfx_probe.c src/backend/msx2/vdp.c \
  "$OUT/bank3.c" "$OUT/bank1.c" "$OUT/bank2.c" \
  "$OUT/bank4.c" "$OUT/bank5.c" "$OUT/bank6.c" "$OUT/bank7.c" \
  > "$OUT/$short.build.log" 2>&1
 test "$(wc -c < "$OUT/gfx_$short.rom" | tr -d ' ')" = 131072
 rm -f "$OUT/result.bin"
 timeout 60s env SDL_AUDIODRIVER=dummy xvfb-run -a \
  "$OPENMSX_HOME/bin/openmsx" -machine C-BIOS_MSX2_64K \
  -cart "$OUT/gfx_$short.rom" -romtype "$mapper" \
  -script tests/vdp/capture_megarom_gfx_probe.tcl \
  > "$OUT/$short.openmsx.log" 2>&1
 cp "$OUT/result.bin" "$OUT/$short.result.bin"
done
python3 - "$OUT" <<'PYVERIFY'
from pathlib import Path
import hashlib,sys
out=Path(sys.argv[1]); expected=bytes.fromhex('a55a0000b00256b002b00274da0000470000000000')
for kind in ('ascii8','ascii16'):
 rom=(out/f'gfx_{kind}.rom').read_bytes(); result=(out/f'{kind}.result.bin').read_bytes()
 assert len(rom)==131072 and rom[:2]==b'AB',(kind,'ROM/header')
 assert result==expected,(kind,'VDP result',result.hex(),expected.hex())
 print(f'PASS {kind}: 688 scroll pixels, 86 PNT lines, 688/688 VR after PNT+SAT, '
       '0/1024 ring mismatches, 0/5760 G3 pattern/color mismatches')
 print('ROM SHA256',hashlib.sha256(rom).hexdigest(),
       'capture SHA256',hashlib.sha256(result).hexdigest())
PYVERIFY
