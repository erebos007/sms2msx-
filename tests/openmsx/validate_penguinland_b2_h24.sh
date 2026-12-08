#!/bin/sh
# Exact local two-mapper H24 original-class gate + H19/H23 diagnostic acceptance; no GitHub Actions.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
: "${SMS2MSX_ORIGINAL_SMS_ROM:?Private original ROM path required}"
: "${Z88DK_HOME:?Local z88dk root required}"
: "${OPENMSX_SYSTEM_DATA:?openMSX share required}"
OPENMSX_BIN=${OPENMSX_BIN:-openmsx}
OUT="$ROOT/build/b2-h24-validation"
mkdir -p "$OUT/roms" "$OUT/openmsx-user/machines" "$OUT/openmsx-user/systemroms"
cp "$ROOT/tests/openmsx/machines/C-BIOS_MSX2_64K.xml" "$OUT/openmsx-user/machines/"
for cbios in cbios_main_msx2.rom cbios_logo_msx2.rom cbios_sub.rom; do
  cp "$OPENMSX_SYSTEM_DATA/machines/$cbios" "$OUT/openmsx-user/systemroms/"
done
export OPENMSX_USER_DATA="$OUT/openmsx-user" SDL_AUDIODRIVER=${SDL_AUDIODRIVER:-dummy}
(
  unset TARGET
  export SMS2MSX_PLAYABLE_MAPPERS="ASCII8 ASCII16"
  export SMS2MSX_C0_DIAGNOSTIC=1 SMS2MSX_B2_DIAGNOSTIC=1 SMS2MSX_B2_H24_DIAGNOSTIC=1
  sh "$ROOT/tools/mapper/build_level01_playable.sh"
)
for mapper in ascii8 ascii16; do
  case "$mapper" in ascii8) typ=ASCII8;; ascii16) typ=ASCII16;; esac
  src="$ROOT/build/penguinland-playable/penguinland_level01_${mapper}.rom"
  test "$(wc -c < "$src" | tr -d ' ')" = 131072
  cp "$src" "$OUT/roms/$mapper.rom"
  cp "$ROOT/build/penguinland-playable/penguinland_level01_${mapper}.map" "$OUT/roms/$mapper.map"
  RESULT_ADDR=$(awk '$1 == "_pl_level01_results" { print "0x" substr($3, 2); exit }' "$OUT/roms/$mapper.map")
  test -n "$RESULT_ADDR"
  export RESULT_ADDR
  sha256sum "$OUT/roms/$mapper.rom"
  export B2_PROBE_OUT="$OUT/$mapper.txt" B2_PROBE_PNG="$OUT/$mapper.png"
  if command -v xvfb-run >/dev/null 2>&1; then
    xvfb-run -a "$OPENMSX_BIN" -machine C-BIOS_MSX2_64K \
      -cart "$OUT/roms/$mapper.rom" -romtype "$typ" \
      -script "$ROOT/tests/openmsx/penguinland_b2_h24_probe.tcl" \
      > "$OUT/$mapper.log" 2>&1
  else
    "$OPENMSX_BIN" -machine C-BIOS_MSX2_64K \
      -cart "$OUT/roms/$mapper.rom" -romtype "$typ" \
      -script "$ROOT/tests/openmsx/penguinland_b2_h24_probe.tcl" \
      > "$OUT/$mapper.log" 2>&1
  fi
done
# Check the actual resident PNT before the accelerated camera evicts row 10.
for mapper in ascii8 ascii16; do
  case "$mapper" in ascii8) typ=ASCII8;; ascii16) typ=ASCII16;; esac
  RESULT_ADDR=$(awk '$1 == "_pl_level01_results" { print "0x" substr($3, 2); exit }' "$OUT/roms/$mapper.map")
  test -n "$RESULT_ADDR"
  export RESULT_ADDR
  export H24_EARLY_OUT="$OUT/$mapper-early.txt"
  if command -v xvfb-run >/dev/null 2>&1; then
    xvfb-run -a "$OPENMSX_BIN" -machine C-BIOS_MSX2_64K \
      -cart "$OUT/roms/$mapper.rom" -romtype "$typ" \
      -script "$ROOT/tests/openmsx/penguinland_b2_h24_early_vram.tcl" \
      > "$OUT/$mapper-early.log" 2>&1
  else
    "$OPENMSX_BIN" -machine C-BIOS_MSX2_64K \
      -cart "$OUT/roms/$mapper.rom" -romtype "$typ" \
      -script "$ROOT/tests/openmsx/penguinland_b2_h24_early_vram.tcl" \
      > "$OUT/$mapper-early.log" 2>&1
  fi
done
python3 - "$OUT" <<'PY'
from pathlib import Path
import sys
root=Path(sys.argv[1]);d={}
for m in ('ascii8','ascii16'):
 d[m]=dict(line.split('=',1) for line in (root/f'{m}.txt').read_text().splitlines())
 r=d[m]
 expected={'ram_00':199,'ram_10':0,'ram_11':0,'ram_12':43,'ram_13':0,
   'ram_20':165,'ram_21':5,'ram_22':0,
   'ram_28':6,'ram_29':0,'ram_30':25,'ram_31':3,
   'ram_32':64,'ram_33':5,'ram_34':1,
   'ram_35':2,'ram_36':6,'ram_37':0,'ram_38':25,'vdp_r23':88,
   'pnt20_tl':25,'pnt20_tr':26,'pnt20_bl':27,'pnt20_br':28,
   'pnt40_tl':5,'pnt40_tr':6,'pnt40_bl':7,'pnt40_br':8}
 for k,v in expected.items():
  assert r[k]==str(v),(m,k,r[k],v)
 print('PASS',m,'H19 40->60->00->40; H23 20->60->00; PNT')
for m in ('ascii8','ascii16'):
 early=dict(line.split('=',1) for line in (root/f'{m}-early.txt').read_text().splitlines())
 expected_early={'gate':2,'changes':6,'class':0,'tile':25,
                 'h24_tl':25,'h24_tr':26,'h24_bl':27,'h24_br':28}
 for k,v in expected_early.items():
  assert early[k]==str(v),(m,'H24 VRAM flush',k,early[k],v)
 assert int(early['scroll'])<=10,(m,'row evicted before H24 VRAM check')
 print('PASS',m,'H24 early resident PNT 25,26,27,28 after six phases')
assert d['ascii8'].items()==d['ascii16'].items() or all(
 d['ascii8'][k]==d['ascii16'][k] for k in expected), 'mapper divergence'
print('PASS dual mapper H24 -> H23 source-aligned, H19/H23 synthetic diagnostic; original SMS player FSM not ported')
PY