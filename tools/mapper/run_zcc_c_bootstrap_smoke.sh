#!/bin/sh
set -eu
SELF_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$SELF_DIR/../.." && pwd)
. "$ROOT/tools/env.sh"
[ -x "$Z88DK_HOME/bin/zcc" ] || Z88DK_HOME="$ROOT/.tools/build/z88dk-src/z88dk"
[ -x "$OPENMSX_HOME/bin/openmsx" ] || OPENMSX_HOME="$ROOT/.tools/openmsx-extract/openmsx-22.0-linux-x86_64-bin"
export PATH="$Z88DK_HOME/bin:$PATH" ZCCCFG="$Z88DK_HOME/lib/config"
export OPENMSX_SYSTEM_DATA="$OPENMSX_HOME/share"
OUT=${SMS2MSX_MAPPER_TEST_OUT:-"$ROOT/build/msx-megarom-mappers"}
mkdir -p "$OUT" "$OPENMSX_USER_DATA/machines" "$OPENMSX_USER_DATA/systemroms"
cp "$ROOT/tests/openmsx/machines/C-BIOS_MSX2_64K.xml" "$OPENMSX_USER_DATA/machines/"
for rom in cbios_main_msx2.rom cbios_logo_msx2.rom cbios_sub.rom; do
  source_rom=$(find "$OPENMSX_HOME" -type f -name "$rom" -print -quit)
  test -n "$source_rom" || exit 3
  cp "$source_rom" "$OPENMSX_USER_DATA/systemroms/$rom"
done
for kind in ascii8 ascii16; do
  (
    cd "$OUT"
    rm -f zcc-result.bin
    case "$kind" in ascii8) romtype=ASCII8 ;; ascii16) romtype=ASCII16 ;; esac
    "$Z88DK_HOME/bin/zcc" +msx -subtype=rom "-pragma-define:MAPPER_$romtype" -create-app \
      -o "zcc_$kind" "$ROOT/tests/memory/megarom_c_bootstrap_probe.c" >"zcc_$kind.build.log" 2>&1
    python3 - "$kind" <<'PYROM'
import sys
from pathlib import Path
kind=sys.argv[1]
src=Path(f'zcc_{kind}.rom').read_bytes()
assert len(src)==16384 and src[:2]==b'AB', (kind,len(src))
Path(f'zcc_{kind}_128k.rom').write_bytes(src+b'\xff'*(131072-len(src)))
PYROM
    timeout 18s env OPENMSX_SYSTEM_DATA="$OPENMSX_SYSTEM_DATA" OPENMSX_USER_DATA="$OPENMSX_USER_DATA" SDL_AUDIODRIVER=dummy \
      xvfb-run -a "$OPENMSX_HOME/bin/openmsx" -machine C-BIOS_MSX2_64K \
      -cart "$OUT/zcc_${kind}_128k.rom" -romtype "$romtype" \
      -script "$SELF_DIR/capture_zcc_c_bootstrap.tcl" >"zcc_$kind.openmsx.log" 2>&1
    mv zcc-result.bin "zcc_${kind}-result.bin"
  )
done
python3 - "$OUT" <<'PYVERIFY'
import sys
from pathlib import Path
out=Path(sys.argv[1]);expected=bytes((0xA5,0x5A,0xCC))
for kind in ('ascii8','ascii16'):
    r=(out/f'zcc_{kind}-result.bin').read_bytes()
    assert r==expected,(kind,r.hex())
    print('PASS z88dk C bootstrap',kind,'ROM 128 KiB (padded), RAM signature',r.hex())
PYVERIFY
