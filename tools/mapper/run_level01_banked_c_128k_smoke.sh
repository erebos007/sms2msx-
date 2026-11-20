#!/bin/sh
# Prove the converted real Level01 PNT lives in switchable ROM bank 3, not RAM.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
if [ -f "$ROOT/tools/env.sh" ]; then . "$ROOT/tools/env.sh"; fi
Z88DK_HOME=${Z88DK_HOME:-"$ROOT/.tools/build/z88dk-src/z88dk"}
OPENMSX_HOME=${OPENMSX_HOME:-"$ROOT/.tools/openmsx-22.0"}
OPENMSX_SYSTEM_DATA=${OPENMSX_SYSTEM_DATA:-"$OPENMSX_HOME/share"}
OPENMSX_USER_DATA=${OPENMSX_USER_DATA:-"$ROOT/.tools/openmsx-user"}
export ZCCCFG="${ZCCCFG:-$Z88DK_HOME/lib/config}" OPENMSX_SYSTEM_DATA OPENMSX_USER_DATA
PATH="$Z88DK_HOME/bin:$PATH"; export PATH
[ -x "$Z88DK_HOME/bin/zcc" ] && [ -x "$OPENMSX_HOME/bin/openmsx" ] || {
 echo 'Missing pinned zcc or openMSX' >&2; exit 3;
}
OUT=${SMS2MSX_MAPPER_TEST_OUT:-"$ROOT/build/level01-banked-c-128k"}
SRC="$ROOT/tests/mapper/c_128k"
GAME="$ROOT/tests/mapper/level01_bank_128k"
mkdir -p "$OUT" "$OPENMSX_USER_DATA/machines" "$OPENMSX_USER_DATA/systemroms"
cp "$ROOT/tests/openmsx/machines/C-BIOS_MSX2_64K.xml" "$OPENMSX_USER_DATA/machines/"
for filename in cbios_main_msx2.rom cbios_logo_msx2.rom cbios_sub.rom; do
 source_rom=$(find "$OPENMSX_HOME" -type f -name "$filename" -print -quit)
 [ -n "$source_rom" ] || { echo "Missing $filename" >&2; exit 3; }
 cp "$source_rom" "$OPENMSX_USER_DATA/systemroms/$filename"
done
python3 "$ROOT/tools/mapper/generate_level01_banked_c.py" \
 --source "$ROOT/games/PenguinLand/assets/Level1_V9938_runtime_assets_v1.zip.b64" \
 --out "$OUT/level01_bank3.c" > "$OUT/level01-asset.log"
for kind in ascii8 ascii16; do
 case "$kind" in ascii8) mapper=ASCII8;; ascii16) mapper=ASCII16;; esac
 (
  cd "$OUT"
  "$Z88DK_HOME/bin/zcc" +msx -subtype=rom "-pragma-define:MAPPER_$mapper" \
   -create-app -m -I"$SRC" -o "level01_$kind" "$GAME/main.c" \
   "$SRC/bank1.c" "$SRC/bank2.c" "$SRC/bank3.c" "$SRC/bank4.c" \
   "$SRC/bank5.c" "$SRC/bank6.c" "$SRC/bank7.c" "$OUT/level01_bank3.c" \
   > "$kind.build.log" 2>&1
  [ "$(wc -c < "level01_$kind.rom" | tr -d ' ')" = 131072 ] || exit 1
  rm -f result.bin
  timeout 25s env SDL_AUDIODRIVER=dummy xvfb-run -a \
   "$OPENMSX_HOME/bin/openmsx" -machine C-BIOS_MSX2_64K \
   -cart "$OUT/level01_$kind.rom" -romtype "$mapper" \
   -script "$ROOT/tools/mapper/capture_level01_banked_c_128k.tcl" \
   > "$kind.openmsx.log" 2>&1
  mv result.bin "$kind.result.bin"
 )
done
python3 - "$OUT" <<'PYVERIFY'
from pathlib import Path
import hashlib,sys
root=Path(sys.argv[1]);expected=bytes((0xA5,0x5A,0,42,38,41,44,47,50,53,25,0,0xD4,0xEA))
for kind in ('ascii8','ascii16'):
 rom=(root/f'level01_{kind}.rom').read_bytes()
 result=(root/f'{kind}.result.bin').read_bytes()
 mapping=(root/f'level01_{kind}.map').read_text(errors='replace')
 assert len(rom)==131072 and rom[:2]==b'AB',(kind,'rom')
 assert result==expected,(kind,result.hex(),expected.hex())
 assert any('_level01_world ' in line and 'RODATA_3' in line for line in mapping.splitlines()),(kind,'asset not in bank3')
 print(f'PASS {kind}: Level01 3520-byte PNT in ROM bank3, CRC EAD4, '
       f'ROM SHA-256={hashlib.sha256(rom).hexdigest()}, '
       f'result SHA-256={hashlib.sha256(result).hexdigest()}')
PYVERIFY
