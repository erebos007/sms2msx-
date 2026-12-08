#!/bin/sh
# First interactive vertical slice: input-only controller path and H28 egg transition.
# Requires the user-owned SMS ROM locally; never upload it to the repository.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
: "${SMS2MSX_ORIGINAL_SMS_ROM:?Set the path to the original user-owned Penguin Land SMS ROM}"
: "${OPENMSX_SYSTEM_DATA:?Set openMSX 22.0 share directory}"
: "${OPENMSX_USER_DATA:?Set openMSX machine configuration directory}"
OPENMSX_BIN=${OPENMSX_BIN:-openmsx}
OPENMSX_MACHINE=${OPENMSX_MACHINE:-C-BIOS_MSX2_64K}
OUT=${PL_EGG_ACCEPTANCE_OUT:-"$ROOT/build/egg-playable-acceptance"}
mkdir -p "$OUT"
SMS2MSX_PLAYABLE_MAPPERS='ASCII8 ASCII16' SMS2MSX_B2_LIVE=1 SMS2MSX_EGG_PLAYABLE=1 SMS2MSX_EGG_H28_START=1 \
  sh "$ROOT/tools/mapper/build_level01_playable.sh" > "$OUT/build.log" 2>&1
export SDL_AUDIODRIVER=${SDL_AUDIODRIVER:-dummy}
for mapper in ascii8 ascii16; do
 case "$mapper" in ascii8) romtype=ASCII8;; ascii16) romtype=ASCII16;; esac
 rom="$ROOT/build/penguinland-playable/penguinland_level01_$mapper.rom"
 cp "$rom" "$OUT/$mapper.rom"
 cp "$ROOT/build/penguinland-playable/penguinland_level01_$mapper.map" "$OUT/$mapper.map"
 RESULT_ADDR=$(awk '$1 == "_pl_level01_results" { print "0x" substr($3, 2); exit }' "$OUT/$mapper.map")
 test -n "$RESULT_ADDR"
 export RESULT_ADDR
 scenarios='action control'
 if [ "${SMS2MSX_ONEGG_EXPERIMENT:-0}" = "1" ]; then
  scenarios="$scenarios onegg"
  export ONEGG_H28_FIXTURE=1
  ONEGG_ADDR=$(awk '$1 == "_pl_player_on_egg" { print "0x" substr($3, 2); exit }' "$OUT/$mapper.map")
  EGG_X_ADDR=$(awk '$1 == "_pl_preview_egg_x" { print "0x" substr($3, 2); exit }' "$OUT/$mapper.map")
  test -n "$ONEGG_ADDR" && test -n "$EGG_X_ADDR"
  export ONEGG_ADDR EGG_X_ADDR
 fi
 for scenario in $scenarios; do
  export PROBE_SCENARIO="$scenario" PROBE_OUT="$OUT/$mapper-$scenario.trace" PROBE_PNG="$OUT/$mapper-$scenario.png"
  replay=penguinland_egg_playable_replay.tcl
  if [ "$scenario" = onegg ]; then replay=penguinland_b017_natural_replay.tcl; fi
  if command -v xvfb-run >/dev/null 2>&1; then
   xvfb-run -a "$OPENMSX_BIN" -machine "$OPENMSX_MACHINE" -cart "$rom" -romtype "$romtype" \
      -script "$ROOT/tests/openmsx/$replay" > "$OUT/$mapper-$scenario.log" 2>&1
  else
   "$OPENMSX_BIN" -machine "$OPENMSX_MACHINE" -cart "$rom" -romtype "$romtype" \
      -script "$ROOT/tests/openmsx/$replay" > "$OUT/$mapper-$scenario.log" 2>&1
  fi
 done
done
python3 - "$OUT" "${SMS2MSX_ONEGG_EXPERIMENT:-0}" <<'PY'
from pathlib import Path
import sys,hashlib,re
out=Path(sys.argv[1]); records={}
expect_onegg=sys.argv[2]=='1'
for mapper in ('ascii8','ascii16'):
 rom=(out/f'{mapper}.rom').read_bytes()
 assert len(rom)==131072
 print(mapper,'ROM_SHA256',hashlib.sha256(rom).hexdigest())
 m=(out/f'{mapper}.map').read_text()
 for symbol in ('_pl_onegg_runtime_enter', '_pl_onegg_runtime_service'):
  present = re.search(rf'^{symbol}\s*= \$[0-9A-Fa-f]+', m, re.M) is not None
  assert present == expect_onegg, (mapper, symbol, 'unexpected OnEgg linkage')
 if expect_onegg:
  evidence=(out/f'{mapper}-onegg.trace').read_text().splitlines()
  assert any(line.startswith('PASS entered=1 exited=1 vblank_overruns=0 pending_failures=0 ') for line in evidence), (mapper, evidence)
  assert (out/f'{mapper}-onegg.png').stat().st_size>3000, (mapper, 'OnEgg capture missing')
  print('PASS',mapper,'natural OnEgg in H28 ROM')
 sizes={symbol:int(value,16) for symbol,value in re.findall(
     r'^(__CODE_END_head|__CODE_4_size|__RODATA_4_size)\s*= \$([0-9A-Fa-f]+)',m,re.M)}
 assert len(sizes)==3, (mapper,'missing fixed CODE or bank 4 symbols',sizes)
 head=sizes['__CODE_END_head']
 bank4=sizes['__CODE_4_size']+sizes['__RODATA_4_size']
 assert head<0x5f00, f'{mapper}: fixed bank overflow {head:x}'
 assert 0<bank4<0x4000, f'{mapper}: bank 4 CODE+RODATA {bank4:#06x} outside allowed range'
 print(mapper,'fixed_CODE_end',f'{head:04x}','bank4_CODE+RODATA',f'{bank4:04x}')
 for scenario in ('action','control'):
  data=dict(line.split('=',1) for line in (out/f'{mapper}-{scenario}.trace').read_text().splitlines())
  v=lambda k:int(data[k]); records[mapper,scenario]=data
  assert v('before_ram_0')==v('after_ram_0')==199, (mapper,scenario,'boot')
  # Eleven base layers, plus visible enemy layers within the V9938 SAT.
  assert all(11<=v(k)<=32 for k in ('before_ram_15','after_ram_15')), (mapper,scenario,'source SAT entries')
  assert v('before_ram_35')==18 and v('before_ram_36')==80
  assert v('before_ram_12')==0
  # H28 is an egg transition contract. The source 8.8 player controller
  # coasts after the preceding LEFT inputs, so retain only the semantic
  # requirement that the player remains on the starting platform.
  assert 96<=v('before_ram_1')<=136 and v('before_ram_2')==64
  assert v('after_ram_10')==v('after_ram_13')==0
  assert v('before_ram_39')==v('after_ram_39')==0
  pnt=[v('after_pnt_'+s) for s in ('tl','tr','bl','br')]
  if scenario=='action':
   assert v('after_ram_12')==4, (mapper,'egg landing should scroll 32 pixels')
   assert [v('after_ram_'+str(i)) for i in (40,41,42)]==[1,1,6]
   assert v('after_ram_35')==18 and v('after_ram_37')==0
   assert v('after_ram_36')==112 and v('after_ram_38')>0
   assert pnt==[25,26,27,28]
  else:
   assert v('after_ram_12')==0, (mapper,'control must not request egg scroll')
   assert [v('after_ram_'+str(i)) for i in (40,41,42)]==[0,0,0]
   assert [v('after_ram_'+str(i)) for i in (35,36,37,38)]==[18,80,0,0]
   assert pnt==[1,2,3,4]
  assert (out/f'{mapper}-{scenario}.png').stat().st_size>3000, 'renderer capture missing'
  print('PASS',mapper,scenario,'egg',v('after_ram_35'),'Y',v('after_ram_36'),'PNT',pnt)
for scenario in ('action','control'):
 a=records['ascii8',scenario]; b=records['ascii16',scenario]
 for k in ('after_ram_0','after_ram_35','after_ram_37','after_ram_40','after_ram_41','after_ram_42'):
  assert a[k]==b[k],(scenario,k)
print('PASS full dual-mapper real-input egg vertical slice')
PY
