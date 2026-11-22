#!/bin/sh
# P0 Agent C acceptance: H08/H25/H28 bank4 MegaROM ASCII8/ASCII16 on openMSX.
# Does NOT turn on egg state transition in the normal Penguin Land game.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
: "${Z88DK_HOME:?export Z88DK_HOME=.../z88dk}"
: "${OPENMSX_SYSTEM_DATA:?export OPENMSX_SYSTEM_DATA=.../openmsx/share}"
OPENMSX_BIN=${OPENMSX_BIN:-openmsx}
OUT="$ROOT/build/egg-h28-megarom"
mkdir -p "$OUT/user/machines" "$OUT/user/systemroms"
cp "$ROOT/tests/openmsx/machines/C-BIOS_MSX2_64K.xml" "$OUT/user/machines/"
for rom in cbios_main_msx2.rom cbios_logo_msx2.rom cbios_sub.rom; do
  cp "$OPENMSX_SYSTEM_DATA/machines/$rom" "$OUT/user/systemroms/"
done
export OPENMSX_USER_DATA="$OUT/user" SDL_AUDIODRIVER=dummy
export ZCCCFG="$Z88DK_HOME/lib/config" PATH="$Z88DK_HOME/bin:$PATH"
for bank in 1 2 3 5 6 7; do
  printf '#pragma bank %s\nunsigned char pr42_bank%s(void){return %s;}\n' \
    "$bank" "$bank" "$bank" > "$OUT/bank$bank.c"
done
for mapper in ASCII8 ASCII16; do
  case "$mapper" in ASCII8) short=ascii8;; ASCII16) short=ascii16;; esac
  base="$OUT/egg_h28_$short"
  "$Z88DK_HOME/bin/zcc" +msx -subtype=rom "-pragma-define:MAPPER_$mapper" \
    -DPL_MUTABLE_BANKED -create-app -m \
    -I"$ROOT/games/PenguinLand/runtime" -o "$base" \
    "$ROOT/tests/test_egg_h28_megarom.c" \
    "$ROOT/games/PenguinLand/runtime/egg_state12.c" \
    "$ROOT/games/PenguinLand/runtime/egg_state12_world.c" \
    "$ROOT/games/PenguinLand/runtime/egg_state12_prefilter.c" \
    "$ROOT/games/PenguinLand/runtime/egg_state12_step.c" \
    "$OUT/bank1.c" "$OUT/bank2.c" "$OUT/bank3.c" \
    "$OUT/bank5.c" "$OUT/bank6.c" "$OUT/bank7.c" \
    > "$base.build.log" 2>&1
  test "$(wc -c < "$base.rom" | tr -d ' ')" = 131072
  export PR42_PROBE_OUT="$base.trace"
  if command -v xvfb-run >/dev/null 2>&1; then
    xvfb-run -a "$OPENMSX_BIN" -machine C-BIOS_MSX2_64K \
      -cart "$base.rom" -romtype "$mapper" \
      -script "$ROOT/tests/openmsx/egg_h28_megarom_probe.tcl" \
      > "$base.openmsx.log" 2>&1
  else
    "$OPENMSX_BIN" -machine C-BIOS_MSX2_64K \
      -cart "$base.rom" -romtype "$mapper" \
      -script "$ROOT/tests/openmsx/egg_h28_megarom_probe.tcl" \
      > "$base.openmsx.log" 2>&1
  fi
  sha256sum "$base.rom"
done
python3 - "$OUT" <<'PY'
from pathlib import Path
import re,sys
p=Path(sys.argv[1]); outcomes=[]
for mapper in ('ascii8','ascii16'):
    data=dict(line.split('=',1) for line in (p/f'egg_h28_{mapper}.trace').read_text().splitlines())
    values=[int(data[f'ram_{i:02d}']) for i in range(16)]
    expected=[165,0,18,96,96,1,19,64,95,3,18,0,18,90,0,0]
    assert values==expected,(mapper,values,expected)
    sm=(p/f'egg_h28_{mapper}.map').read_text()
    code=int(re.search(r'^__CODE_END_head\s*= \$([0-9A-Fa-f]+)',sm,re.M).group(1),16)
    size=int(re.search(r'^__CODE_4_size\s*= \$([0-9A-Fa-f]+)',sm,re.M).group(1),16)
    assert code<0x5f00,(mapper,code)
    assert size>0,(mapper,'no bank4 code')
    outcomes.append(values)
    print(f'PASS {mapper.upper()}: fixed=0x{code:04X}, bank4=0x{size:04X}, '
          'STAY=0 ENTER13=1 UNRESOLVED=3 OVERLAP_STAY=0')
assert outcomes[0]==outcomes[1]
print('PASS H28: both mappers identical, real Z80 bank4 execution and RAM readback')
PY