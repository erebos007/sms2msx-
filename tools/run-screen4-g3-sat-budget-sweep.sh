#!/bin/sh
# CPU reserve sensitivity of fixed 8-byte PNT upload: OTIR vs OUTI x8.
# Emulator-only; this does NOT simulate sound hardware or model its ISR.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT"
. "$ROOT/tools/env.sh"
export PATH="$Z88DK_HOME/bin:$PATH" ZCCCFG="$Z88DK_HOME/lib/config"
OUT=build/sat-budget
ASSETS=build/screen4-assets
mkdir -p "$OUT" "$ASSETS" "$OPENMSX_USER_DATA/machines" "$OPENMSX_USER_DATA/systemroms"
cp tests/openmsx/machines/C-BIOS_MSX2_64K.xml "$OPENMSX_USER_DATA/machines/"
for rom in cbios_main_msx2.rom cbios_logo_msx2.rom cbios_sub.rom; do
  source_rom=$(find "$OPENMSX_HOME/share" -name "$rom" -type f -print -quit)
  test -n "$source_rom" || { echo "missing $rom" >&2; exit 3; }
  cp "$source_rom" "$OPENMSX_USER_DATA/systemroms/$rom"
done
python3 - <<'PYASSET'
from pathlib import Path
import base64,io,hashlib,zipfile
assets=Path('games/PenguinLand/assets'); out=Path('build/screen4-assets')
with zipfile.ZipFile(io.BytesIO(base64.b64decode((assets/'Level1_V9938_runtime_assets_v1.zip.b64').read_bytes()))) as z:
 for name in ('level01_patterns_v9938_packed_90.bin','level01_tilemap_v9938_compact.bin'):
  (out/name).write_bytes(z.read(name))
cram=base64.b64decode((assets/'level01_sms_cram.bin.b64').read_bytes()) if (assets/'level01_sms_cram.bin.b64').is_file() else (assets/'level01_sms_cram.bin').read_bytes()
assert len(cram)==16 and hashlib.sha256(cram).hexdigest()=='30db728f6575e9a326f1935e823dd683c7666f45eedcc9399b01315ac9e89acd'
(out/'level01_sms_cram.bin').write_bytes(cram)
PYASSET
python3 tools/extract/pack_level01_screen4_g3.py --patterns "$ASSETS/level01_patterns_v9938_packed_90.bin" --tilemap "$ASSETS/level01_tilemap_v9938_compact.bin" --out-dir "$ASSETS" >"$OUT/pack.log"
python3 tools/extract/convert_sms_cram_to_v9938.py --cram "$ASSETS/level01_sms_cram.bin" --out-bin "$ASSETS/level01_v9938_palette.bin" --out-header "$ASSETS/level01_v9938_palette.h" >"$OUT/palette.log"
python3 tools/mapper/generate_level01_sat_bank3.py --assets "$ASSETS" --out "$OUT/bank3.c" >"$OUT/bank3.log"
for bank in 1 2 4 5 6 7; do
 printf '#pragma bank %s\nunsigned char bank%s(void){return %s;}\n' "$bank" "$bank" "$bank" > "$OUT/bank$bank.c"
done
: "${SMS2MSX_BUDGET_PADS:=0 112 128 152 160 255}"
: "${SMS2MSX_BUDGET_MAPPERS:=ASCII8 ASCII16}"
: "${SMS2MSX_BUDGET_REPEAT:=1}"
for mapper in $SMS2MSX_BUDGET_MAPPERS; do
 case "$mapper" in ASCII8) short=ascii8;; ASCII16) short=ascii16;; *) echo 'invalid mapper' >&2; exit 2;; esac
 for pad in $SMS2MSX_BUDGET_PADS; do
  for mode in otir outi8; do
   extra=''
   test "$mode" = outi8 && extra='-DSMS2MSX_BENCH_OUTI8'
   prefix="$OUT/${short}_${mode}_p${pad}"
   "$Z88DK_HOME/bin/zcc" +msx -subtype=rom "-pragma-define:MAPPER_$mapper" "-DSMS2MSX_BENCH_PAD_ITER=$pad" $extra -create-app -m -I"$ASSETS" \
    -o "$prefix" tests/vdp/screen4_g3_banked_sat_budget_probe.c \
    src/backend/msx2/vdp.c src/backend/msx2/vdp_burst.c \
    src/backend/msx2/sprite_sat.c src/backend/msx2/sprite_sat_writer.c \
    "$OUT/bank1.c" "$OUT/bank2.c" "$OUT/bank3.c" "$OUT/bank4.c" "$OUT/bank5.c" "$OUT/bank6.c" "$OUT/bank7.c" \
    >"$prefix.build.log" 2>&1
   test "$(wc -c < "$prefix.rom" | tr -d ' ')" = 131072
   for rep in $(seq 1 "$SMS2MSX_BUDGET_REPEAT"); do
    rm -f build/screen4-g3-sat-moving-result.bin
    timeout 50s env SDL_AUDIODRIVER=dummy xvfb-run -a \
     "$OPENMSX_HOME/bin/openmsx" -machine C-BIOS_MSX2_64K \
     -cart "$prefix.rom" -romtype "$mapper" \
     -script tests/vdp/capture_screen4_g3_banked_sat_moving.tcl >"$prefix.r${rep}.openmsx.log" 2>&1
    test -s build/screen4-g3-sat-moving-result.bin
    cp build/screen4-g3-sat-moving-result.bin "$prefix.r${rep}.result.bin"
    cp build/screen4-g3-sat-moving-sat.bin "$prefix.r${rep}.sat.bin"
    cp build/screen4-g3-sat-moving-colors.bin "$prefix.r${rep}.colors.bin"
    cp "build/sat-megarom-next/independent_pnt.bin" "$prefix.r${rep}.pnt.bin"
    cp "build/sat-megarom-next/independent_patterns.bin" "$prefix.r${rep}.patterns.bin"
    cp "build/sat-megarom-next/independent_g3colors.bin" "$prefix.r${rep}.g3colors.bin"
   done
   python3 - "$prefix" "$SMS2MSX_BUDGET_REPEAT" <<'PYVERIFY'
from pathlib import Path
import hashlib,sys
prefix=Path(sys.argv[1]); repeat=int(sys.argv[2]); assets=Path('build/screen4-assets')
world=(assets/'screen4_g3_pnt_world.bin').read_bytes()
ring=bytearray(1024)
for row in range(86,118):
 ring[(row&31)*32:((row&31)+1)*32]=world[row*32:row*32+32] if row<110 else bytes(32)
reference={k:(assets/file).read_bytes()[:720] for k,file in [('patterns','screen4_g3_patterns.bin'),('g3colors','screen4_g3_colors.bin')]}
results=[]
for rep in range(1,repeat+1):
 base=f'{prefix}.r{rep}'
 r=Path(base+'.result.bin').read_bytes();results.append(r)
 assert len(r)==20 and r[:8]==bytes.fromhex('a55a000000000900') and r[12:]==bytes.fromhex('100003ef0f2f56b0'),(base,r.hex())
 good=int.from_bytes(r[8:10],'little'); missed=int.from_bytes(r[10:12],'little')
 assert good+missed==691,(base,good,missed)
 assert Path(base+'.sat.bin').read_bytes()[:16]==bytes.fromhex('ef3800000f7600002fb40000d8000000'),base
 assert Path(base+'.colors.bin').read_bytes()==bytes([14]*16+[15]*16+[6]*16),base
 assert Path(base+'.pnt.bin').read_bytes()==ring,(base,'PNT')
 for kind,expected in reference.items():
  got=Path(base+f'.{kind}.bin').read_bytes()
  assert len(got)==8192
  for group in range(4):
   assert got[group*2048:group*2048+720]==expected,(base,kind,group)
 assert r[1]==0x5a
 assert Path(str(prefix)+'.rom').stat().st_size==131072
 print(f'{prefix.name} run={rep}: good={good} missed={missed} sha256={hashlib.sha256(r).hexdigest()}',flush=True)
assert all(r==results[0] for r in results),('NONDETERMINISTIC',prefix.name)
PYVERIFY
  done
 done
done
python3 - <<'PYREPORT'
import csv,hashlib,os
from pathlib import Path
out=Path('build/sat-budget'); rows=[]
for f in sorted(out.glob('*.r1.result.bin')):
 stem=f.name.removesuffix('.r1.result.bin')
 mapper,mode,pad=stem.split('_'); pad=int(pad[1:]); r=f.read_bytes()
 rows.append(dict(mapper=mapper,mode=mode,pad_iterations=pad,extra_cpu_tstates=(17*pad+2 if pad else 0),vblank_pass=int.from_bytes(r[8:10],'little'),vblank_miss=int.from_bytes(r[10:12],'little'),rom_sha256=hashlib.sha256((out/(stem+'.rom')).read_bytes()).hexdigest(),result_sha256=hashlib.sha256(r).hexdigest()))
with (out/'measurements.csv').open('w',newline='') as f:
 w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
for row in rows:print(row['mapper'],row['mode'],row['pad_iterations'],'pass',row['vblank_pass'],'miss',row['vblank_miss'])
PYREPORT
