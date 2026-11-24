#!/bin/sh
# Local-only acceptance: H32 explicit synthetic source-scene trigger and
# negative guard; NOT original SMS input-driven physical push fidelity.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
: "${SMS2MSX_ORIGINAL_SMS_ROM:?private source ROM required}"
: "${OPENMSX_SYSTEM_DATA:?openMSX system share required}"
OPENMSX_BIN=${OPENMSX_BIN:-openmsx}
OUT=${H32_ACCEPTANCE_OUT:-"$ROOT/build/h32-rock-acceptance"}
export OPENMSX_USER_DATA="$OUT/openmsx-user"
mkdir -p "$OPENMSX_USER_DATA/machines" "$OPENMSX_USER_DATA/systemroms"
cp "$ROOT/tests/openmsx/machines/C-BIOS_MSX2_64K.xml" "$OPENMSX_USER_DATA/machines/"
for cbios in cbios_main_msx2.rom cbios_logo_msx2.rom cbios_sub.rom; do
  cp "$OPENMSX_SYSTEM_DATA/machines/$cbios" "$OPENMSX_USER_DATA/systemroms/"
done
if ! command -v xvfb-run >/dev/null 2>&1 && [ -z "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]; then
  export SDL_VIDEODRIVER="${SDL_VIDEODRIVER:-offscreen}"
fi
for variant in positive negative; do
  if [ "$variant" = negative ]; then neg=1; else neg=0; fi
  SMS2MSX_PLAYABLE_MAPPERS='ASCII8 ASCII16' SMS2MSX_B2_LIVE=1 \
    SMS2MSX_H32_TEST=1 SMS2MSX_H32_NEGATIVE=$neg \
    sh "$ROOT/tools/mapper/build_level01_playable.sh" > "$OUT/$variant-build.log" 2>&1
  for mapper in ascii8 ascii16; do
    case "$mapper" in ascii8) typ=ASCII8;; ascii16) typ=ASCII16;; esac
    rom="$ROOT/build/penguinland-playable/penguinland_level01_$mapper.rom"
    map="$ROOT/build/penguinland-playable/penguinland_level01_$mapper.map"
    cp "$rom" "$OUT/$variant-$mapper.rom"
    cp "$map" "$OUT/$variant-$mapper.map"
    export H32_VARIANT="$variant" H32_PROBE_OUT="$OUT/$variant-$mapper.trace" \
      H32_PROBE_PNG="$OUT/$variant-$mapper.png" SDL_AUDIODRIVER=dummy
    if command -v xvfb-run >/dev/null 2>&1; then
      xvfb-run -a "$OPENMSX_BIN" -machine C-BIOS_MSX2_64K -cart "$rom" -romtype "$typ" \
        -script "$ROOT/tests/openmsx/penguinland_h32_rock_demo.tcl" > "$OUT/$variant-$mapper.log" 2>&1
    else
      "$OPENMSX_BIN" -machine C-BIOS_MSX2_64K -cart "$rom" -romtype "$typ" \
        -script "$ROOT/tests/openmsx/penguinland_h32_rock_demo.tcl" > "$OUT/$variant-$mapper.log" 2>&1
    fi
  done
done
python3 - "$OUT" <<'PY'
from pathlib import Path
import hashlib,re,sys
out=Path(sys.argv[1])
for variant in ('positive','negative'):
 for mapper in ('ascii8','ascii16'):
  tag=f'{variant}-{mapper}'
  rom=(out/f'{tag}.rom').read_bytes()
  assert len(rom)==131072,(tag,'ROM length')
  m=(out/f'{tag}.map').read_text()
  def sym(key,optional=False):
   match=re.search(r'^'+re.escape(key)+r'\s*= \$([0-9a-fA-F]+)',m,re.M)
   if optional and not match:return 0
   assert match,(tag,key)
   return int(match.group(1),16)
  assert sym('__CODE_END_head')<0x5f00,(tag,'fixed CODE overflow')
  assert sym('__CODE_4_size')+sym('__RODATA_4_size')<0x4000,(tag,'bank4 overflow')
  assert sym('__CODE_5_size')+sym('__RODATA_5_size',True)<0x4000,(tag,'bank5 overflow')
  data=dict(line.split('=',1) for line in (out/f'{tag}.trace').read_text().splitlines())
  v=lambda n:int(data[f'ram_{n}'])
  assert v(0)==199 and v(13)==0,(tag,'boot/scheduler')
  assert data['variant']==variant
  pnt=list(map(int,data['pnt_rock'].split()))
  if variant=='positive':
   assert [v(i) for i in (16,17,18,19,31,32,34)]==[0,136,212,1,1,1,1],(tag,data)
   assert pnt==[110,111,112,113],(tag,pnt)
   assert v(15)==1,(tag,'SAT count')
  else:
   assert [v(i) for i in (16,17,19,31,32,34)]==[0,0,0,0,0,0],(tag,data)
   assert pnt==[5,6,7,8],(tag,pnt)
   assert v(15)==1,(tag,'SAT count')
  print(tag,'PASS',hashlib.sha256(rom).hexdigest())
PY
