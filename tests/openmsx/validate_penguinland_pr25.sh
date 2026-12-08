#!/bin/sh
# Local-only PR #25 MegaROM validation. No GitHub Actions.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
: "${SMS2MSX_ORIGINAL_SMS_ROM:?Path to private original SMS ROM required}"
: "${Z88DK_HOME:?Set Z88DK_HOME to the local z88dk root}"
: "${OPENMSX_SYSTEM_DATA:?Set OPENMSX_SYSTEM_DATA to openMSX share directory}"
OPENMSX_BIN=${OPENMSX_BIN:-openmsx}
OUT="$ROOT/build/pr25-validation"
# POSIX sh: do not depend on brace expansion.
mkdir -p "$OUT/no-diagnostic" "$OUT/diagnostic" "$OUT/openmsx-user/machines" "$OUT/openmsx-user/systemroms"
# The checked-in C-BIOS 64KiB MSX2 machine profile names the ROMs by SHA1.
# Make the redistributable C-BIOS firmware visible to the custom profile.
for cbios in cbios_main_msx2.rom cbios_logo_msx2.rom cbios_sub.rom; do
    test -f "$OPENMSX_SYSTEM_DATA/machines/$cbios"
    cp "$OPENMSX_SYSTEM_DATA/machines/$cbios" "$OUT/openmsx-user/systemroms/$cbios"
done
cp "$ROOT/tests/openmsx/machines/C-BIOS_MSX2_64K.xml" "$OUT/openmsx-user/machines/"
export OPENMSX_USER_DATA="$OUT/openmsx-user"
export SDL_AUDIODRIVER=${SDL_AUDIODRIVER:-dummy}
PROBE="$ROOT/tests/openmsx/penguinland_c0_pr25_probe.tcl"
build_mode() {
    label=$1; diag=$2
    (unset TARGET; export SMS2MSX_PLAYABLE_MAPPERS="ASCII8 ASCII16"
     export SMS2MSX_C0_DIAGNOSTIC="$diag"
     sh "$ROOT/tools/mapper/build_level01_playable.sh")
    for mapper in ascii8 ascii16; do
        src="$ROOT/build/penguinland-playable/penguinland_level01_${mapper}.rom"
        test "$(wc -c < "$src" | tr -d ' ')" = 131072
        cp "$src" "$OUT/$label/$mapper.rom"
        cp "${src%.rom}.map" "$OUT/$label/$mapper.map"
        sha256sum "$OUT/$label/$mapper.rom"
    done
}
build_mode no-diagnostic 0
build_mode diagnostic 1
for label in no-diagnostic diagnostic; do
    for mapper in ascii8 ascii16; do
        case "$mapper" in ascii8) romtype=ASCII8;; ascii16) romtype=ASCII16;; esac
        rom="$OUT/$label/$mapper.rom"
        RESULT_ADDR=$(awk '$1 == "_pl_level01_results" { print "0x" substr($3, 2); exit }' "$OUT/$label/$mapper.map")
        test -n "$RESULT_ADDR"
        export RESULT_ADDR
        export SMS2MSX_PROBE_REPORT="$OUT/$label/$mapper.txt"
        export SMS2MSX_PROBE_PNG="$OUT/$label/$mapper.png"
        if command -v xvfb-run >/dev/null 2>&1; then
            xvfb-run -a "$OPENMSX_BIN" -machine C-BIOS_MSX2_64K \
                -cart "$rom" -romtype "$romtype" -script "$PROBE" \
                > "$OUT/$label/$mapper.openmsx.log" 2>&1
        else
            "$OPENMSX_BIN" -machine C-BIOS_MSX2_64K \
                -cart "$rom" -romtype "$romtype" -script "$PROBE" \
                > "$OUT/$label/$mapper.openmsx.log" 2>&1
        fi
    done
done
python3 - "$OUT" <<'PY'
from pathlib import Path
import sys
root=Path(sys.argv[1])
def load(name):
    return dict(line.split('=',1) for line in (root/name).read_text().splitlines())
for mode in ('no-diagnostic','diagnostic'):
    a=load(f'{mode}/ascii8.txt'); b=load(f'{mode}/ascii16.txt')
    assert a['ram_00']==b['ram_00']=='199', (mode,'runtime marker')
    assert a['ram_13']==b['ram_13']=='0', (mode,'pending scheduler failure')
    for field in ('ram_20','ram_21','ram_22','ram_23','ram_24','ram_25','ram_26','ram_12','pnt_tl','pnt_tr','pnt_bl','pnt_br'):
        assert a[field]==b[field],(mode,field,a[field],b[field])
    for frame in (a,b):
        assert frame['ram_10']==frame['ram_11']=='0', (mode,'VDP line overrun')
        assert frame['vdp_r23']==str(8*int(frame['ram_12'])), (mode,'VDP scroll register')
    if mode=='no-diagnostic':
        assert a['ram_20']==a['ram_21']=='0',(mode,'optional guard violated')
        assert a['ram_12']=='0', (mode,'unexpected diagnostic camera sweep')
    else:
        assert a['ram_20']=='165',(mode,'C0 transition did not finish')
        assert a['ram_21']=='5',(mode,'phase count')
        assert a['ram_22']=='0',(mode,'final class')
        assert int(a['ram_12'])>=27,(mode,'WORLD 50 not reached')
        assert a['ram_24']=='20',(mode,'WORLD revisions')
        assert a['ram_25']=='3',(mode,'WORLD/PNT update status')
        assert a['ram_26']=='0',(mode,'event queue still active')
        assert a['pnt_tl']==a['ram_23'],(mode,'PNT not synchronized')
        quartet=tuple(int(a[k]) for k in ('pnt_tl','pnt_tr','pnt_bl','pnt_br'))
        assert quartet in ((25,26,27,28),(29,30,31,32),(33,34,35,36),(82,83,84,85)),(mode,'real C0 phase-1 artwork quartet',quartet)
    print('PASS',mode,'ASCII8/ASCII16',a['ram_12'],a['ram_21'],a['pnt_tl'])
print('NOTE: real gameplay input/egg gate and non-diagnostic source-vs-main binary identity not established')
PY
