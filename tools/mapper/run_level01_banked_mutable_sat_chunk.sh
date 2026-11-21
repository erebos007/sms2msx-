#!/bin/sh
# Local-only regression: mutable WORLD/dirty/recovery and 3 synthetic sprites
# in 128-KiB ASCII8 + ASCII16 MegaROM. No GitHub Actions.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$ROOT"
SMS2MSX_ROOT="$ROOT"
export SMS2MSX_ROOT
. "$ROOT/tools/env.sh"
export PATH="$Z88DK_HOME/bin:$PATH" ZCCCFG="$Z88DK_HOME/lib/config"
export OPENMSX_SYSTEM_DATA="$OPENMSX_HOME/share"
export OPENMSX_USER_DATA="${OPENMSX_USER_DATA:-$ROOT/.tools/openmsx-user}"
test -x "$Z88DK_HOME/bin/zcc" && test -x "$OPENMSX_HOME/bin/openmsx"
OUT="$ROOT/build/mutable-sat-chunk"
ASSETS="$ROOT/build/screen4-assets"
mkdir -p "$OUT" "$ASSETS" "$OPENMSX_USER_DATA/machines" "$OPENMSX_USER_DATA/systemroms"
cp tests/openmsx/machines/C-BIOS_MSX2_64K.xml "$OPENMSX_USER_DATA/machines/"
for r in cbios_main_msx2.rom cbios_logo_msx2.rom cbios_sub.rom; do
    source_rom=$(find "$OPENMSX_HOME/share" -type f -name "$r" -print -quit)
    test -n "$source_rom" || { echo "Missing C-BIOS $r" >&2; exit 3; }
    cp "$source_rom" "$OPENMSX_USER_DATA/systemroms/$r"
done
python3 - <<'PYASSET'
from pathlib import Path
import base64,io,hashlib,zipfile
assets=Path('games/PenguinLand/assets'); out=Path('build/screen4-assets')
with zipfile.ZipFile(io.BytesIO(base64.b64decode((assets/'Level1_V9938_runtime_assets_v1.zip.b64').read_bytes()))) as z:
    for filename in ('level01_patterns_v9938_packed_90.bin','level01_tilemap_v9938_compact.bin'):
        (out/filename).write_bytes(z.read(filename))
cram=base64.b64decode((assets/'level01_sms_cram.bin.b64').read_bytes())
assert len(cram)==16
assert hashlib.sha256(cram).hexdigest()=='30db728f6575e9a326f1935e823dd683c7666f45eedcc9399b01315ac9e89acd'
(out/'level01_sms_cram.bin').write_bytes(cram)
PYASSET
python3 tools/extract/pack_level01_screen4_g3.py \
    --patterns "$ASSETS/level01_patterns_v9938_packed_90.bin" \
    --tilemap "$ASSETS/level01_tilemap_v9938_compact.bin" \
    --out-dir "$ASSETS" >"$OUT/assets.log"
python3 tools/extract/convert_sms_cram_to_v9938.py \
    --cram "$ASSETS/level01_sms_cram.bin" \
    --out-bin "$ASSETS/level01_v9938_palette.bin" \
    --out-header "$ASSETS/level01_v9938_palette.h" >"$OUT/palette.log"
python3 tools/mapper/generate_level01_sat_bank3.py --assets "$ASSETS" \
    --out "$OUT/bank3.c" >"$OUT/bank3.log"
for bank in 1 2 4 5 6 7; do
    printf '#pragma bank %s\nunsigned char bank%s(void){return %s;}\n' \
        "$bank" "$bank" "$bank" >"$OUT/bank$bank.c"
done
: "${SMS2MSX_MUTABLE_SAT_REPEAT:=2}"
: "${SMS2MSX_MUTABLE_SAT_MAPPERS:=ASCII8 ASCII16}"
: "${SMS2MSX_MUTABLE_SAT_POLICIES:=g3default otir}"
: "${SMS2MSX_MUTABLE_SAT_RACE:=0}"
: "${SMS2MSX_MUTABLE_SAT_RECOVERY16:=0}"
: "${SMS2MSX_MUTABLE_SAT_RECOVERY32:=0}"
: "${SMS2MSX_MUTABLE_SAT_SPARSE:=0}"
: "${SMS2MSX_MUTABLE_SAT_DISTRIBUTED:=0}"
: "${SMS2MSX_MUTABLE_SAT_CAPTURE_MID:=0}"
: "${SMS2MSX_MUTABLE_SAT_CAPTURE_AFTER:=0}"
: "${SMS2MSX_MUTABLE_SAT_CAPTURE_SLOT:=0}"
: "${SMS2MSX_MUTABLE_SAT_REQUIRE_VBLANK:=0}"
case "$SMS2MSX_MUTABLE_SAT_REQUIRE_VBLANK" in 0|1);; *) echo "invalid strict VBlank setting" >&2; exit 2;; esac
if [ "$SMS2MSX_MUTABLE_SAT_RECOVERY32" = 1 ] && [ "$SMS2MSX_MUTABLE_SAT_SPARSE" != 1 ]; then
    echo "RECOVERY32 is only implemented for the selective PNT recovery diagnostic" >&2
    exit 2
fi
if [ "$SMS2MSX_MUTABLE_SAT_CAPTURE_MID" = 1 ] &&
   { [ "$SMS2MSX_MUTABLE_SAT_RECOVERY16" != 1 ] || [ "$SMS2MSX_MUTABLE_SAT_SPARSE" != 1 ]; }; then
    echo "Intermediate 16-byte PNT capture requires SPARSE=1 and RECOVERY16=1" >&2
    exit 2
fi
for mapper in $SMS2MSX_MUTABLE_SAT_MAPPERS; do
    case "$mapper" in ASCII8) short=ascii8;; ASCII16) short=ascii16;; *) exit 2;; esac
    for policy in $SMS2MSX_MUTABLE_SAT_POLICIES; do
        case "$policy" in otir) extra=-DSMS2MSX_VDP_TRANSFER8_STRATEGY=0;; outi8) extra=-DSMS2MSX_VDP_TRANSFER8_STRATEGY=1;; g3default) extra=;; *) exit 2;; esac
        rom="$OUT/${short}_${policy}"
        raceflag=""
        if [ "$SMS2MSX_MUTABLE_SAT_RACE" = 1 ]; then
            raceflag="-DSMS2MSX_TEST_REVISION_RACE"
            rom="${rom}_race"
        fi
        paceflag=""
        if [ "$SMS2MSX_MUTABLE_SAT_RECOVERY16" = 1 ]; then
            paceflag="-DSMS2MSX_TEST_RECOVERY16"
            rom="${rom}_recovery16"
        fi
        if [ "$SMS2MSX_MUTABLE_SAT_RECOVERY32" = 1 ]; then
            if [ "$SMS2MSX_MUTABLE_SAT_RECOVERY16" = 1 ]; then echo "Cannot select both recovery sizes" >&2; exit 2; fi
            paceflag="-DSMS2MSX_TEST_RECOVERY32"
            rom="${rom}_recovery32"
        fi
        sparseflag=""
        if [ "$SMS2MSX_MUTABLE_SAT_SPARSE" = 1 ]; then
            sparseflag="-DPL_PNT_SPARSE_RECOVERY"
            rom="${rom}_sparse"
        fi
        distribute_flag=""
        if [ "$SMS2MSX_MUTABLE_SAT_DISTRIBUTED" = 1 ]; then
            distribute_flag="-DSMS2MSX_TEST_DISTRIBUTED_EDITS"
            rom="${rom}_distributed"
        fi
        midflag=""
        if [ "$SMS2MSX_MUTABLE_SAT_CAPTURE_MID" = 1 ]; then
            midflag="-DSMS2MSX_CAPTURE_MID_RECOVERY"
            rom="${rom}_mid"
        fi
        afterflag=""
        if [ "$SMS2MSX_MUTABLE_SAT_CAPTURE_AFTER" = 1 ]; then
            afterflag="-DSMS2MSX_CAPTURE_AFTER_RECOVERY"
            rom="${rom}_after"
        fi
        slotflag=""
        if [ "$SMS2MSX_MUTABLE_SAT_CAPTURE_SLOT" = 1 ]; then
            test "$SMS2MSX_MUTABLE_SAT_SPARSE" = 1 || { echo "SLOT capture requires SPARSE=1" >&2; exit 2; }
            test "$SMS2MSX_MUTABLE_SAT_RECOVERY32" = 1 || { echo "SLOT capture requires RECOVERY32=1" >&2; exit 2; }
            slotflag="-DSMS2MSX_TEST_SLOT_ROLLOVER -DSMS2MSX_CAPTURE_SLOT_ROLLOVER"
            rom="${rom}_slot"
        fi
        "$Z88DK_HOME/bin/zcc" +msx -subtype=rom "-pragma-define:MAPPER_$mapper" \
            -DPL_MUTABLE_BANKED $extra $raceflag $paceflag $sparseflag $distribute_flag $midflag $afterflag $slotflag -create-app -m \
            -I"$ASSETS" -I"$ROOT/games/PenguinLand/runtime" \
            -o "$rom" tests/vdp/screen4_g3_banked_mutable_sat_chunk_probe.c \
            src/backend/msx2/vdp.c src/backend/msx2/vdp_burst.c \
            src/backend/msx2/sprite_sat.c src/backend/msx2/sprite_sat_writer.c \
            games/PenguinLand/runtime/world_collision.c \
            games/PenguinLand/runtime/pnt_ring_recovery.c \
            games/PenguinLand/runtime/pnt_dirty_queue.c \
            games/PenguinLand/runtime/pnt_frame_scheduler.c \
            games/PenguinLand/runtime/pnt_chunk_upload.c \
            "$OUT/bank1.c" "$OUT/bank2.c" "$OUT/bank3.c" "$OUT/bank4.c" \
            "$OUT/bank5.c" "$OUT/bank6.c" "$OUT/bank7.c" \
            >"$rom.build.log" 2>&1
        test "$(wc -c < "$rom.rom" | tr -d ' ')" = 131072
        python3 - "$rom.map" <<'PYMAP'
from pathlib import Path
import re,sys
m=Path(sys.argv[1]).read_text()
a=re.search(r'^__CODE_END_head\s*= \$([0-9A-Fa-f]+)',m,re.M)
assert a and int(a.group(1),16)<0x5F00,('fixed code enters reserved safety margin below bank window',a.group(1) if a else None)
PYMAP
        n=1
        while [ "$n" -le "$SMS2MSX_MUTABLE_SAT_REPEAT" ]; do
            case "$n" in ''|*[!0-9]*) echo 'noninteger repetition count' >&2; exit 2;; esac
            capture_dir="$OUT/${short}_${policy}_run$n"
            mkdir -p "$capture_dir"
            rm -f "$capture_dir"/*.bin
            SMS2MSX_CAPTURE_SLOT="$SMS2MSX_MUTABLE_SAT_CAPTURE_SLOT" SMS2MSX_CAPTURE_AFTER="$SMS2MSX_MUTABLE_SAT_CAPTURE_AFTER" SMS2MSX_CAPTURE_MID="$SMS2MSX_MUTABLE_SAT_CAPTURE_MID" SMS2MSX_CAPTURE_DIR="$capture_dir" timeout 50s env SDL_AUDIODRIVER=dummy \
                xvfb-run -a "$OPENMSX_HOME/bin/openmsx" \
                -machine C-BIOS_MSX2_64K -cart "$rom.rom" -romtype "$mapper" \
                -script tests/vdp/capture_megarom_mutable_sat_chunk.tcl \
                >"$capture_dir/openmsx.log" 2>&1
            if [ "$SMS2MSX_MUTABLE_SAT_CAPTURE_SLOT" = 1 ]; then
                test -s "$capture_dir/slot_reuse_pnt.bin"
                test -s "$capture_dir/slot_reuse_meta.bin"
                python3 tools/mapper/verify_sparse_slot_reuse_capture.py \
                    --assets "$ASSETS" --capture-dir "$capture_dir"
                n=$((n+1))
                continue
            fi
            if [ "$SMS2MSX_MUTABLE_SAT_CAPTURE_AFTER" = 1 ]; then
                test -s "$capture_dir/after_recovery_pnt.bin"
                test -s "$capture_dir/after_recovery_meta.bin"
                python3 tools/mapper/verify_sparse_after_recovery.py \
                    --assets "$ASSETS" --capture-dir "$capture_dir"
                n=$((n+1))
                continue
            fi
            if [ "$SMS2MSX_MUTABLE_SAT_CAPTURE_MID" = 1 ]; then
                test -s "$capture_dir/intermediate_pnt.bin"
                test -s "$capture_dir/intermediate_meta.bin"
                python3 tools/mapper/verify_sparse_mid_recovery.py \
                    --assets "$ASSETS" --capture-dir "$capture_dir"
                n=$((n+1))
                continue
            fi
            strictflag=""
            if [ "$SMS2MSX_MUTABLE_SAT_REQUIRE_VBLANK" = 1 ]; then strictflag="--require-zero-vblank-misses"; fi
            python3 tools/mapper/verify_mutable_sat_chunk.py \
                --assets "$ASSETS" --capture-dir "$capture_dir" --policy "$policy" \
                --race "$SMS2MSX_MUTABLE_SAT_RACE" --recovery16 "$SMS2MSX_MUTABLE_SAT_RECOVERY16" --recovery32 "$SMS2MSX_MUTABLE_SAT_RECOVERY32" --sparse "$SMS2MSX_MUTABLE_SAT_SPARSE" --distributed "$SMS2MSX_MUTABLE_SAT_DISTRIBUTED" $strictflag
            n=$((n+1))
        done
    done
done
