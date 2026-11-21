#!/bin/sh
# FULL-SCREEN R#23 sprite mode 2 SAT D8h terminator visual regression.
# Locally compiled and run; never triggers a GitHub Action.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
if [ -f "$ROOT/tools/env.sh" ]; then . "$ROOT/tools/env.sh"; fi
if [ ! -x "${Z88DK_HOME:-}/bin/zcc" ]; then Z88DK_HOME="$ROOT/.tools/build/z88dk-src/z88dk"; fi
if [ ! -x "${OPENMSX_HOME:-}/bin/openmsx" ]; then OPENMSX_HOME="$ROOT/.tools/openmsx-22.0"; fi
[ -x "$Z88DK_HOME/bin/zcc" ] && [ -x "$OPENMSX_HOME/bin/openmsx" ] || {
 echo 'Pinned z88dk and openMSX required; use existing DevLab' >&2; exit 3;
}
export ZCCCFG="$Z88DK_HOME/lib/config" OPENMSX_SYSTEM_DATA="$OPENMSX_HOME/share"
export OPENMSX_USER_DATA="${OPENMSX_USER_DATA:-$ROOT/.tools/openmsx-user}"
PATH="$Z88DK_HOME/bin:$PATH"; export PATH
OUT="$ROOT/build/sprite-sat-sweep"
mkdir -p "$OUT" "$OPENMSX_USER_DATA/machines" "$OPENMSX_USER_DATA/systemroms"
cd "$ROOT"
cp tests/openmsx/machines/C-BIOS_MSX2_64K.xml "$OPENMSX_USER_DATA/machines/"
for filename in cbios_main_msx2.rom cbios_logo_msx2.rom cbios_sub.rom; do
 source_rom=$(find "$OPENMSX_HOME/share" -name "$filename" -type f -print -quit)
 [ -n "$source_rom" ] || { echo "Missing $filename" >&2; exit 3; }
 if [ "$source_rom" != "$OPENMSX_USER_DATA/systemroms/$filename" ]; then
  cp "$source_rom" "$OPENMSX_USER_DATA/systemroms/$filename"
 fi
done
for r23 in 0 192 255; do
 for y in 215 216 217; do
  id="sat_y${y}_r${r23}"
  "$Z88DK_HOME/bin/zcc" +msx -subtype=rom2 -create-app \
   "-DSAT_FIRST_Y=$y" "-DSPRITE_SCROLL_R23=$r23" \
   -o "$OUT/$id" \
   tests/vdp/screen4_sprite_sat_terminator_probe.c src/backend/msx2/vdp.c \
   > "$OUT/$id.build.log" 2>&1
  [ "$(wc -c < "$OUT/$id.rom" | tr -d ' ')" = 16384 ] || exit 1
  rm -f "$OUT/current.png" "$OUT/current_result.bin"
  timeout 15s env SDL_AUDIODRIVER=dummy xvfb-run -a \
   "$OPENMSX_HOME/bin/openmsx" -machine C-BIOS_MSX2_64K \
   -cart "$OUT/$id.rom" -script tests/vdp/capture_screen4_sprite_sat_terminator.tcl \
   > "$OUT/$id.openmsx.log" 2>&1
  cp "$OUT/current.png" "$OUT/$id.png"
  cp "$OUT/current_result.bin" "$OUT/$id.result.bin"
 done
done
python3 - "$OUT" <<'PYVERIFY'
from pathlib import Path
from PIL import Image
import hashlib,sys
p=Path(sys.argv[1])
for r23 in (0,192,255):
 # The second sprite (world Y=96) is displayed at (96-R#23) modulo 256.
 y=24+((96-r23)&255)+4 # 24px screenshot upper border, +4px inside sprite
 x=154 # 32px screenshot left border + 120px SAT X + 2px inside
 colors={}
 for raw in (215,216,217):
  name=f'sat_y{raw}_r{r23}'
  result=(p/f'{name}.result.bin').read_bytes()
  assert result==bytes((0xA5,0x5A,raw,r23)),(name,'RAM',result.hex())
  im=Image.open(p/f'{name}.png').convert('RGB')
  assert im.size==(320,240),(name,'image size',im.size)
  colors[raw]=im.getpixel((x,y))
 assert colors[215]==colors[217] and colors[216]!=colors[215],(r23,colors)
 print(f'PASS R#23={r23}: SAT D7h / D9h preserve sprite #2, D8h terminates it; pixels={colors}')
for f in sorted(p.glob('sat_y*_r*.rom')):
 print('SHA-256',f.name,hashlib.sha256(f.read_bytes()).hexdigest())
PYVERIFY
