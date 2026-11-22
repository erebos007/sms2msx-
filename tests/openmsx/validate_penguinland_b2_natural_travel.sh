#!/bin/sh
# Validates genuine movement + jump + keyboard B2 on the UNFIXTURED live ROM.
# Does not compile new binaries, does not run GitHub Actions.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
: "${B2_NATURAL_ASCII8_ROM:?Set path to previously validated non-fixtured ASCII8 ROM}"
: "${B2_NATURAL_ASCII16_ROM:?Set path to previously validated non-fixtured ASCII16 ROM}"
: "${OPENMSX_SYSTEM_DATA:?Set openMSX 22 shared data path}"
: "${OPENMSX_USER_DATA:?Set writable directory with C-BIOS_MSX2_64K machine profile}"
OPENMSX_BIN=${OPENMSX_BIN:-openmsx}
OUT=${B2_NATURAL_OUTPUT_DIR:-"$ROOT/build/b2-natural-travel"}
mkdir -p "$OUT"
export SDL_AUDIODRIVER=${SDL_AUDIODRIVER:-dummy}
python3 - "$B2_NATURAL_ASCII8_ROM" "$B2_NATURAL_ASCII16_ROM" <<'PY'
import hashlib,sys
expected=['585560639ef1b67096d0248cc6fdc54321683f2bd01436021e691ef3c59733b7',
          'bb01716967f2ec2ca00a678551823261ddafa9c58ae0851f5be3199134c684b4']
for path,sha in zip(sys.argv[1:],expected):
 data=open(path,'rb').read()
 assert len(data)==131072 and hashlib.sha256(data).hexdigest()==sha,(path,'unexpected ROM: maybe test-position fixture or altered revision')
PY
for mapper in ascii8 ascii16; do
 case "$mapper" in
  ascii8) rom=$B2_NATURAL_ASCII8_ROM; romtype=ASCII8;;
  ascii16) rom=$B2_NATURAL_ASCII16_ROM; romtype=ASCII16;;
 esac
 for scenario in control action; do
  export B2_NATURAL_SCENARIO="$scenario" B2_NATURAL_RESULT="$OUT/$mapper-$scenario.txt"
  if command -v xvfb-run >/dev/null 2>&1; then
   xvfb-run -a "$OPENMSX_BIN" -machine C-BIOS_MSX2_64K -cart "$rom" -romtype "$romtype" -script "$ROOT/tests/openmsx/penguinland_b2_natural_travel.tcl" > "$OUT/$mapper-$scenario.log" 2>&1
  else
   "$OPENMSX_BIN" -machine C-BIOS_MSX2_64K -cart "$rom" -romtype "$romtype" -script "$ROOT/tests/openmsx/penguinland_b2_natural_travel.tcl" > "$OUT/$mapper-$scenario.log" 2>&1
  fi
 done
done
python3 - "$OUT" <<'PY'
from pathlib import Path
import sys
out=Path(sys.argv[1]); table={}
for mapper in ('ascii8','ascii16'):
 for scenario in ('control','action'):
  p=out/f'{mapper}-{scenario}.txt'
  v=dict(line.split('=',1) for line in p.read_text().splitlines())
  table[mapper,scenario]=v
  for when in ('before','after'):
   assert v[f'{when}_ram_0']=='199',(mapper,scenario,'boot')
   assert v[f'{when}_ram_1']=='122' and v[f'{when}_ram_2']=='80',(mapper,scenario,'natural travel')
   assert v[f'{when}_ram_9']=='1',(mapper,scenario,'grounded')
   assert v[f'{when}_ram_10']=='0' and v[f'{when}_ram_13']=='0',(mapper,scenario,'VDP/scheduler')
  assert [int(v[f'before_{x}']) for x in ('tl','tr','bl','br')]==[1,2,3,4],(mapper,scenario,'pre-PNT')
  assert [int(v[f'before_ram_{i}']) for i in (40,41,42)]==[0,0,0]
  if scenario=='action':
   assert [int(v[f'after_ram_{i}']) for i in (40,41,42,43,44,45,46)]==[1,1,6,2,0,0,0],(mapper,scenario,'live input/phase')
   assert [int(v[f'after_{x}']) for x in ('tl','tr','bl','br')]==[25,26,27,28],(mapper,scenario,'real PNT mutation')
  else:
   assert [int(v[f'after_ram_{i}']) for i in (40,41,42)]==[0,0,0]
   assert [int(v[f'after_{x}']) for x in ('tl','tr','bl','br')]==[1,2,3,4]
  print('PASS',mapper,scenario,'player',v['after_ram_1'],v['after_ram_2'],'phases',v['after_ram_42'])
for scenario in ('control','action'):
 a,b=table['ascii8',scenario],table['ascii16',scenario]
 for k in a:
  if k.endswith('_ram_3') or k.endswith('_ram_4'): continue
  assert a[k]==b[k],(scenario,k,a[k],b[k])
print('PASS: no-position-injection input-only WORLD(12,10) 20→60→00 with VRAM readback; egg causality NOT tested')
PY