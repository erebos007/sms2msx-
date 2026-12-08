#!/bin/sh
# Local-only exact dual-mapper test: actual MSX keyboard CTRL, no synthetic B2 edge.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
: "${SMS2MSX_ORIGINAL_SMS_ROM:?Verified original SMS ROM required}"
: "${Z88DK_HOME:?z88dk 2.5 required}"
: "${OPENMSX_SYSTEM_DATA:?openMSX share path required}"
OPENMSX_BIN=${OPENMSX_BIN:-openmsx}
OUT="$ROOT/build/b2-live-validation"
mkdir -p "$OUT/roms" "$OUT/openmsx-user/machines" "$OUT/openmsx-user/systemroms"
cp "$ROOT/tests/openmsx/machines/C-BIOS_MSX2_64K.xml" "$OUT/openmsx-user/machines/"
for cbios in cbios_main_msx2.rom cbios_logo_msx2.rom cbios_sub.rom; do
 cp "$OPENMSX_SYSTEM_DATA/machines/$cbios" "$OUT/openmsx-user/systemroms/"
done
export OPENMSX_USER_DATA="$OUT/openmsx-user" SDL_AUDIODRIVER=${SDL_AUDIODRIVER:-dummy}
( unset TARGET
  export SMS2MSX_PLAYABLE_MAPPERS="ASCII8 ASCII16" SMS2MSX_B2_LIVE=1 SMS2MSX_B2_LIVE_TEST_POSITION=1
  unset SMS2MSX_C0_DIAGNOSTIC SMS2MSX_B2_DIAGNOSTIC SMS2MSX_B2_H24_DIAGNOSTIC
  sh "$ROOT/tools/mapper/build_level01_playable.sh" )
for mapper in ascii8 ascii16; do
 case "$mapper" in ascii8) romtype=ASCII8;; ascii16) romtype=ASCII16;; esac
 src="$ROOT/build/penguinland-playable/penguinland_level01_${mapper}.rom"
 test "$(wc -c < "$src" | tr -d ' ')" = 131072
 cp "$src" "$OUT/roms/$mapper.rom"
 cp "$ROOT/build/penguinland-playable/penguinland_level01_${mapper}.map" "$OUT/roms/$mapper.map"
 RESULT_ADDR=$(awk '$1 == "_pl_level01_results" { print "0x" substr($3, 2); exit }' "$OUT/roms/$mapper.map")
 test -n "$RESULT_ADDR"
 export RESULT_ADDR
 sha256sum "$OUT/roms/$mapper.rom"
 for scenario in ctrl a_held hold none; do
  export B2_LIVE_SCENARIO="$scenario" B2_LIVE_RESULT="$OUT/$mapper-$scenario.txt"
  if command -v xvfb-run >/dev/null 2>&1; then
   xvfb-run -a "$OPENMSX_BIN" -machine C-BIOS_MSX2_64K -cart "$OUT/roms/$mapper.rom" -romtype "$romtype" -script "$ROOT/tests/openmsx/penguinland_b2_live_probe.tcl" > "$OUT/$mapper-$scenario.log" 2>&1
  else
   "$OPENMSX_BIN" -machine C-BIOS_MSX2_64K -cart "$OUT/roms/$mapper.rom" -romtype "$romtype" -script "$ROOT/tests/openmsx/penguinland_b2_live_probe.tcl" > "$OUT/$mapper-$scenario.log" 2>&1
  fi
 done
done
python3 - "$OUT" <<'PYTHON'
from pathlib import Path
import sys
root=Path(sys.argv[1]);read={}
for mapper in ('ascii8','ascii16'):
 for scenario in ('ctrl','a_held','hold','none'):
  p=root/f'{mapper}-{scenario}.txt'
  fields=dict(line.split('=',1) for line in p.read_text().splitlines())
  read[mapper,scenario]=fields
  assert fields['ram_00']=='199',(mapper,scenario,'game boot')
  assert fields['ram_13']=='0',(mapper,scenario,'scheduler failures')
  assert fields['ram_10']=='0',(mapper,scenario,'VBlank overrun')
  actual={k:int(fields[f'ram_{k:02d}']) for k in range(40,48)}
  if scenario in ('ctrl','hold','a_held'):
   assert actual[40]==1 and actual[41]==1 and actual[42]==6, (mapper,scenario,actual)
   assert actual[43]==2 and actual[44]==0 and actual[46]==0,(mapper,scenario,actual)
   assert [int(fields[x]) for x in ('pnt_tl','pnt_tr','pnt_bl','pnt_br')]==[25,26,27,28],(mapper,scenario)
  else:
   assert actual[40]==0 and actual[41]==0 and actual[42]==0,(mapper,scenario,actual)
  print('PASS',mapper,scenario,actual)
for scenario in ('ctrl','a_held','hold','none'):
 for key in ('ram_40','ram_41','ram_42','ram_43','ram_44','ram_45','ram_46','ram_47','pnt_tl','pnt_tr','pnt_bl','pnt_br'):
  assert read['ascii8',scenario][key]==read['ascii16',scenario][key],(scenario,key,'mapper divergence')
print('PASS: dual ASCII8/ASCII16 hardware keyboard CTRL → H24 → H23 → WORLD/PNT; no egg-state link')
PYTHON