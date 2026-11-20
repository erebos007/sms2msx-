#!/bin/sh
# Full-screen SCREEN4/G3 Level01 row streaming from bank3 in real 128KiB ROM.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
if [ -f "$ROOT/tools/env.sh" ]; then . "$ROOT/tools/env.sh"; fi
if [ ! -x "${Z88DK_HOME:-}/bin/zcc" ]; then Z88DK_HOME="$ROOT/.tools/build/z88dk-src/z88dk"; fi
if [ ! -x "${OPENMSX_HOME:-}/bin/openmsx" ]; then OPENMSX_HOME="$ROOT/.tools/openmsx-22.0"; fi
[ -x "$Z88DK_HOME/bin/zcc" ] || { echo 'Missing pinned z88dk 2.5' >&2; exit 3; }
[ -x "$OPENMSX_HOME/bin/openmsx" ] || { echo 'Missing openMSX 22.0' >&2; exit 3; }
export Z88DK_HOME OPENMSX_HOME
export ZCCCFG="$Z88DK_HOME/lib/config" OPENMSX_SYSTEM_DATA="$OPENMSX_HOME/share"
export OPENMSX_USER_DATA="${OPENMSX_USER_DATA:-$ROOT/.tools/openmsx-user}"
export PATH="$Z88DK_HOME/bin:$OPENMSX_HOME/bin:$PATH"
OUT="$ROOT/build/banked-world"
mkdir -p "$OUT" "$OPENMSX_USER_DATA/machines" "$OPENMSX_USER_DATA/systemroms"
cp "$ROOT/tests/openmsx/machines/C-BIOS_MSX2_64K.xml" "$OPENMSX_USER_DATA/machines/"
for rom in cbios_main_msx2.rom cbios_logo_msx2.rom cbios_sub.rom; do
  source_rom=$(find "$OPENMSX_HOME" -type f -name "$rom" -print -quit)
  [ -n "$source_rom" ] || { echo "Missing C-BIOS: $rom" >&2; exit 3; }
  cp "$source_rom" "$OPENMSX_USER_DATA/systemroms/$rom"
done
python3 "$ROOT/tools/mapper/generate_level01_row_bank.py" \
  --source "$ROOT/games/PenguinLand/assets/Level1_V9938_runtime_assets_v1.zip.b64" \
  --out "$OUT/level01_world_bank3.c"
for n in 1 2 4 5 6 7; do
  printf '#pragma bank %s\nunsigned char sms_mapper_bank%s(void) {return %s;}\n' "$n" "$n" "$n" > "$OUT/bank$n.c"
done
cd "$ROOT"
for mapper in ASCII8 ASCII16; do
  case "$mapper" in ASCII8) short=ascii8;; ASCII16) short=ascii16;; esac
  "$Z88DK_HOME/bin/zcc" +msx -subtype=rom "-pragma-define:MAPPER_$mapper" \
    -create-app -m -o "$OUT/row_$short" \
    tests/vdp/screen4_g3_megarom_row_probe.c src/backend/msx2/vdp.c \
    "$OUT/level01_world_bank3.c" "$OUT/bank1.c" "$OUT/bank2.c" \
    "$OUT/bank4.c" "$OUT/bank5.c" "$OUT/bank6.c" "$OUT/bank7.c" \
    > "$OUT/$short.build.log" 2>&1
  test "$(wc -c < "$OUT/row_$short.rom" | tr -d ' ')" = 131072
  rm -f "$OUT/row_result.bin"
  timeout 65s env SDL_AUDIODRIVER=dummy xvfb-run -a \
    "$OPENMSX_HOME/bin/openmsx" -machine C-BIOS_MSX2_64K \
    -cart "$OUT/row_$short.rom" -romtype "$mapper" \
    -script tests/vdp/capture_megarom_row_probe.tcl \
    > "$OUT/$short.openmsx.log" 2>&1
  cp "$OUT/row_result.bin" "$OUT/$short.result.bin"
done
python3 - "$OUT" <<'PYVERIFY'
from pathlib import Path
import hashlib,sys
out=Path(sys.argv[1])
expected=bytes.fromhex('a55a0000b00256b002b00274da')
for kind in ('ascii8','ascii16'):
    rom=(out/f'row_{kind}.rom').read_bytes()
    result=(out/f'{kind}.result.bin').read_bytes()
    assert len(rom)==131072 and rom[:2]==b'AB',(kind,'header/size')
    assert result==expected,(kind,'VDP result',result.hex())
    print('PASS',kind,'688 scroll pixels, 86 row OTIR, 688/688 VR PNT+SAT, 0/1024 ring mismatch')
    print('SHA-256',kind,'ROM',hashlib.sha256(rom).hexdigest(),
          'RAM result',hashlib.sha256(result).hexdigest())
PYVERIFY
