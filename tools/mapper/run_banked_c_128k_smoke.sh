#!/bin/sh
# Real linked 128 KiB z88dk C banked-code integration test.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
if [ -f "$ROOT/tools/env.sh" ]; then . "$ROOT/tools/env.sh"; fi
Z88DK_HOME=${Z88DK_HOME:-"$ROOT/.tools/build/z88dk-src/z88dk"}
OPENMSX_HOME=${OPENMSX_HOME:-"$ROOT/.tools/openmsx-22.0"}
OPENMSX_SYSTEM_DATA=${OPENMSX_SYSTEM_DATA:-"$OPENMSX_HOME/share"}
OPENMSX_USER_DATA=${OPENMSX_USER_DATA:-"$ROOT/.tools/openmsx-user"}
export ZCCCFG="${ZCCCFG:-$Z88DK_HOME/lib/config}" OPENMSX_SYSTEM_DATA OPENMSX_USER_DATA
PATH="$Z88DK_HOME/bin:$PATH"; export PATH
[ -x "$Z88DK_HOME/bin/zcc" ] || { echo 'Missing zcc' >&2; exit 3; }
[ -x "$OPENMSX_HOME/bin/openmsx" ] || { echo 'Missing openMSX' >&2; exit 3; }
OUT=${SMS2MSX_MAPPER_TEST_OUT:-"$ROOT/build/megarom-c-banked-128k"}
SRC="$ROOT/tests/mapper/c_128k"
mkdir -p "$OUT" "$OPENMSX_USER_DATA/machines" "$OPENMSX_USER_DATA/systemroms"
cp "$ROOT/tests/openmsx/machines/C-BIOS_MSX2_64K.xml" "$OPENMSX_USER_DATA/machines/"
for filename in cbios_main_msx2.rom cbios_logo_msx2.rom cbios_sub.rom; do
  source_rom=$(find "$OPENMSX_HOME" -type f -name "$filename" -print -quit)
  [ -n "$source_rom" ] || { echo "Missing C-BIOS: $filename" >&2; exit 3; }
  cp "$source_rom" "$OPENMSX_USER_DATA/systemroms/$filename"
done
for kind in ascii8 ascii16; do
  case "$kind" in ascii8) mapper=ASCII8;; ascii16) mapper=ASCII16;; esac
  (
    cd "$OUT"
    "$Z88DK_HOME/bin/zcc" +msx -subtype=rom "-pragma-define:MAPPER_$mapper" \
      -create-app -m -o "c_128k_$kind" \
      "$SRC/main.c" "$SRC/bank1.c" "$SRC/bank2.c" "$SRC/bank3.c" \
      "$SRC/bank4.c" "$SRC/bank5.c" "$SRC/bank6.c" "$SRC/bank7.c" \
      > "$kind.build.log" 2>&1
    [ "$(wc -c < "c_128k_$kind.rom" | tr -d ' ')" = 131072 ] || {
      echo "Incorrect $kind ROM length" >&2; exit 1;
    }
    rm -f result.bin
    timeout 18s env SDL_AUDIODRIVER=dummy xvfb-run -a \
      "$OPENMSX_HOME/bin/openmsx" -machine C-BIOS_MSX2_64K \
      -cart "$OUT/c_128k_$kind.rom" -romtype "$mapper" \
      -script "$ROOT/tools/mapper/capture_banked_c_128k.tcl" \
      > "$kind.openmsx.log" 2>&1
    mv result.bin "$kind.result.bin"
  )
done
python3 - "$OUT" <<'PYVERIFY'
from pathlib import Path
import hashlib,sys
out=Path(sys.argv[1]);expected=bytes((0xA5,0x5A,0,42,38,41,44,47,50,53,25,0))
for kind in ('ascii8','ascii16'):
    rom=(out/f'c_128k_{kind}.rom').read_bytes()
    result=(out/f'{kind}.result.bin').read_bytes()
    assert len(rom)==131072 and rom[:2]==b'AB',(kind,'ROM size/header')
    assert result==expected,(kind,'result',result.hex(),expected.hex())
    mapping=(out/f'c_128k_{kind}.map').read_text(errors='replace')
    for n in range(1,8):
        assert f'_sms_bank{n}' in mapping,(kind,n,'missing mapped function')
    assert any(line.startswith('_sms_bank1_return_data ') and ', RODATA_1,' in line
               for line in mapping.splitlines()), (kind, 'return data must reside in ROM bank 1')
    print(f'PASS {kind}: genuine 128KiB linked C MegaROM, 8/8 function results, '
          f'bank1->bank2 nested call and bank 1 ROM read after return; '
          f'ROM SHA-256={hashlib.sha256(rom).hexdigest()}, '
          f'result SHA-256={hashlib.sha256(result).hexdigest()}')
PYVERIFY
