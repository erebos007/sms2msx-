#!/bin/sh
# MSX2 128 KiB ASCII8/ASCII16 cross-bank CALL+RET diagnostics.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
. "$ROOT/tools/env.sh"
SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
OUT=${SMS2MSX_MAPPER_TEST_OUT:-"$ROOT/build/msx-megarom-mappers/crossbank"}
[ -x "$OPENMSX_HOME/bin/openmsx" ] || OPENMSX_HOME="$ROOT/.tools/openmsx-extract/openmsx-22.0-linux-x86_64-bin"
export OPENMSX_SYSTEM_DATA="$OPENMSX_HOME/share"
export OPENMSX_USER_DATA=${OPENMSX_USER_DATA:-"$ROOT/.tools/openmsx-user"}
mkdir -p "$OUT" "$OPENMSX_USER_DATA/machines" "$OPENMSX_USER_DATA/systemroms"
cp "$ROOT/tests/openmsx/machines/C-BIOS_MSX2_64K.xml" "$OPENMSX_USER_DATA/machines/"
for rom in cbios_main_msx2.rom cbios_logo_msx2.rom cbios_sub.rom; do
  source_rom=$(find "$OPENMSX_HOME" -type f -name "$rom" -print -quit)
  test -n "$source_rom" || { echo "Missing C-BIOS ROM: $rom" >&2; exit 3; }
  cp "$source_rom" "$OPENMSX_USER_DATA/systemroms/$rom"
done
python3 "$SCRIPT_DIR/build_crossbank_exec.py" --out "$OUT"
for kind in ascii8 ascii16; do
 (
  cd "$OUT"
  rm -f result.bin
  case $kind in ascii8) romtype=ASCII8;; ascii16) romtype=ASCII16;; esac
  timeout 16s env OPENMSX_SYSTEM_DATA="$OPENMSX_SYSTEM_DATA" OPENMSX_USER_DATA="$OPENMSX_USER_DATA" SDL_AUDIODRIVER=dummy \
   xvfb-run -a "$OPENMSX_HOME/bin/openmsx" -machine C-BIOS_MSX2_64K \
   -cart "$OUT/${kind}_crossbank.rom" -romtype "$romtype" \
   -script "$SCRIPT_DIR/capture_crossbank_exec.tcl" >"${kind}.openmsx.log" 2>&1
  mv result.bin "${kind}_crossbank_result.bin"
 )
done
python3 - "$OUT" <<'PYVERIFY'
from pathlib import Path
import hashlib,sys
root=Path(sys.argv[1])
for kind in ('ascii8','ascii16'):
 rom=(root/(kind+'_crossbank.rom')).read_bytes()
 result=(root/(kind+'_crossbank_result.bin')).read_bytes()
 expected=(bytes(v for i in range(16) for v in (0xa0+i,0xaf-i)) if kind=='ascii8'
           else bytes(range(0xa0,0xb0)))
 assert len(rom)==131072 and rom[:4]==b'AB\x10\x40',(kind,'ROM header/size')
 assert len(result)==37,(kind,'result size',len(result))
 assert result[:5]==bytes((0xa5,0x5a,0,8 if kind=='ascii8' else 16,0xd3)),(kind,'status',result.hex())
 assert result[5:5+len(expected)]==expected,(kind,'banked calls',result.hex())
 print(f'PASS {kind}: {len(expected)} cross-bank CALL+RET and data checks; '
       f'ROM sha256={hashlib.sha256(rom).hexdigest()}; '
       f'result sha256={hashlib.sha256(result).hexdigest()}')
PYVERIFY
