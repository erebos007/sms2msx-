#!/bin/sh
# Run from repository root; reuse the installed SMS2MSX DevLab.
set -eu
SELF_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
REPO_ROOT=${SMS2MSX_ROOT:-$(CDPATH= cd -- "$SELF_DIR/../.." && pwd)}
. "$REPO_ROOT/tools/env.sh"
# The cached pinned z88dk source build may be the only full compiler install.
if [ ! -x "$Z88DK_HOME/bin/z80asm" ]; then
  Z88DK_HOME="$REPO_ROOT/.tools/build/z88dk-src/z88dk"
fi
if [ ! -x "$OPENMSX_HOME/bin/openmsx" ]; then
  OPENMSX_HOME="$REPO_ROOT/.tools/openmsx-extract/openmsx-22.0-linux-x86_64-bin"
fi
export OPENMSX_SYSTEM_DATA="$OPENMSX_HOME/share"
export OPENMSX_USER_DATA="${OPENMSX_USER_DATA:-$REPO_ROOT/.tools/openmsx-user}"
OUT=${SMS2MSX_MAPPER_TEST_OUT:-$REPO_ROOT/build/msx-megarom-mappers}
mkdir -p "$OUT" "$OPENMSX_USER_DATA/systemroms" "$OPENMSX_USER_DATA/machines"
cp "$REPO_ROOT/tests/openmsx/machines/C-BIOS_MSX2_64K.xml" "$OPENMSX_USER_DATA/machines/"
for rom in cbios_main_msx2.rom cbios_logo_msx2.rom cbios_sub.rom; do
  source_rom=$(find "$OPENMSX_HOME" -name "$rom" -type f -print -quit)
  test -n "$source_rom" || { echo "Missing C-BIOS: $rom" >&2; exit 3; }
  cp "$source_rom" "$OPENMSX_USER_DATA/systemroms/$rom"
done
python3 "$SELF_DIR/build_mapper_smoke.py" --out "$OUT" --z80asm "$Z88DK_HOME/bin/z80asm"
for kind in ascii8 ascii16; do
  (
    cd "$OUT"
    rm -f mapper-result.bin
    case "$kind" in ascii8) romtype=ASCII8 ;; ascii16) romtype=ASCII16 ;; esac
    timeout 18s env OPENMSX_SYSTEM_DATA="$OPENMSX_SYSTEM_DATA" OPENMSX_USER_DATA="$OPENMSX_USER_DATA" SDL_AUDIODRIVER=dummy \
      xvfb-run -a "$OPENMSX_HOME/bin/openmsx" \
      -machine C-BIOS_MSX2_64K -cart "$OUT/${kind}_128k.rom" -romtype "$romtype" \
      -script "$SELF_DIR/capture_mapper.tcl" >"${kind}.log" 2>&1
    mv mapper-result.bin "${kind}-result.bin"
  )
done
python3 - "$OUT" <<'PYVERIFY'
from pathlib import Path
import hashlib,sys
out=Path(sys.argv[1])
for kind in ('ascii8','ascii16'):
    r=(out/f'{kind}-result.bin').read_bytes()
    rom=(out/f'{kind}_128k.rom').read_bytes()
    mapper_id,count=(8,16) if kind=='ascii8' else (16,8)
    expected=(bytes(v for i in range(16) for v in (0xa0+i,0xa0+15-i))
              if kind=='ascii8' else bytes(range(0xa0,0xb0)))
    assert len(rom)==131072 and rom[:2]==b'AB',(kind,'bad header/size')
    assert len(r)==38, (kind,'bad result length',len(r))
    assert r[:6]==bytes((0xa5,0x5a,0,mapper_id,count,0xd2)),(kind,'bad status',r[:6].hex())
    assert r[6:6+len(expected)]==expected,(kind,'bad signatures',r.hex())
    print(f'PASS {kind}: {count} banks; {len(expected)} signature reads; '
          f'ROM sha256={hashlib.sha256(rom).hexdigest()}; '
          f'result sha256={hashlib.sha256(r).hexdigest()}')
PYVERIFY
