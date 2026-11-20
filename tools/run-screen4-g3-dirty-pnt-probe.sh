#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$ROOT/tools/env.sh"
cd "$ROOT"
sh tools/build-screen4-g3-dirty-pnt-probe.sh
mkdir -p "$OPENMSX_USER_DATA/machines" "$OPENMSX_USER_DATA/systemroms"
cp tests/openmsx/machines/C-BIOS_MSX2_64K.xml "$OPENMSX_USER_DATA/machines/"
for rom in cbios_main_msx2.rom cbios_logo_msx2.rom cbios_sub.rom; do
  source_rom=$(find "$OPENMSX_HOME" -type f -name "$rom" -print -quit)
  test -n "$source_rom" || { echo "Missing C-BIOS ROM: $rom" >&2; exit 3; }
  cp "$source_rom" "$OPENMSX_USER_DATA/systemroms/$rom"
done
rm -f build/screen4-g3-dirty-pnt/result.bin
timeout 35s env SDL_AUDIODRIVER=dummy xvfb-run -a \
  "$OPENMSX_HOME/bin/openmsx" -machine C-BIOS_MSX2_64K \
  -cart build/screen4-g3-dirty-pnt/dirty-pnt.rom \
  -script tests/vdp/capture_screen4_g3_dirty_pnt_probe.tcl \
  >build/screen4-g3-dirty-pnt/openmsx.log 2>&1
python3 - <<'PYVERIFY'
from pathlib import Path
r=Path('build/screen4-g3-dirty-pnt/result.bin').read_bytes()
assert len(r)==29, f'result length {len(r)} != 29'
assert r[:13]==bytes((0xA5,0x5A,0,0,86,176,0xFF,0xFF,0,0,0,120,39)), f'ring or sprite readback failed: {r.hex()}'
u16=lambda offset: r[offset]+(r[offset+1]<<8)
assert u16(13)==688, f'VR start {u16(13)} / 688'
assert u16(15)==688, f'VR after R#23 {u16(15)} / 688'
assert u16(17)==86 and r[19]==86, f'VR after row {u16(17)} / {r[19]}'
assert u16(20)==688, f'VR after SAT {u16(20)} / 688'
assert r[22]==112 and r[23]==0xC7, f'actor final x or marker failed: {r.hex()}'
assert r[24:]==bytes((1,4,0,0,1)), f'dirty PNT result unexpected: {r.hex()}'
print('PASS: SCREEN4/G3 dirty edits, ring 86/86, scroll 688/688, SAT 688/688; S#2 VR high throughout; final SAT X=112')
PYVERIFY
sha256sum build/screen4-g3-dirty-pnt/dirty-pnt.rom build/screen4-g3-dirty-pnt/result.bin
