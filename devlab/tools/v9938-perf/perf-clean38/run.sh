#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
DEVENV="${DEVENV:-$(realpath ../DevEnv-v1.1)}"
python3 assets.py
mkdir -p output
build() {
 local name=$1;shift
 "$DEVENV/bin/z88dk-z80asm" -b -m "$@" -o=output/"$name".rom scroll.asm
}
run() {
 local name=$1 ticks=$2 profile=$3
 # Prevent stale captures from a previous longer run entering the oracle.
 rm -f output/"$name"-[0-9]*.bin
 for pair in START:start_marker TICK:tick_marker PUB:pub_marker FENCE:fence_marker HOLD:hold_marker ADMIT:admit_marker CANCEL:cancel_marker BAND:band_marker SUBMIT:submit_marker COMPLETE:complete_marker CACHE:cache_marker LINE:line_marker EARLY:early_marker STREAMPREP:stream_prep_marker PREBUILD:prebuild_marker PREBEGIN:pre_begin_marker PREDEADLINE:pre_deadline_marker PREFAULT:pre_fault_marker LATE:late_marker TOP:top_marker OVSTAGE:ov_stage_marker PLAN:plan_marker OVBEGIN:ov_begin_marker OVRESUME:ov_resume_marker OVDONE:ov_done_marker OVDROP:stage_drop_marker REJECT:reject_marker COSTREJECT:cost_reject_marker; do
  key=${pair%:*};sym=${pair#*:}
  export "$key=0x$(awk -v sym="$sym" '$1==sym{print substr($3,2)}' output/"$name".map)"
 done
 local romtype=Normal
 if [[ "$profile" == *ascii8 ]]; then
  romtype=ASCII8
  export BANK="0x$(awk '$1=="bank_load_marker"{print substr($3,2)}' output/"$name".map)"
 fi
 export TICKS="$ticks" PROFILE="$profile"
 export TRACE="$(realpath -m output/"$name".tsv)" ATLAS="$(realpath world.bin)" MAP="$(realpath map.bin)" COLORS="$(realpath colors.bin)" PATTERNS="$(realpath patterns.bin)" SAT="$(realpath sat.bin)" BITMAP="$(realpath bitmap.bin)" PAIR="$(realpath pair.bin)" CAPTURE="$(realpath -m output/"$name")"
 H=$(mktemp -d)
 HOME="$H" SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy timeout 180 "$DEVENV/bin/openmsx" -machine C-BIOS_MSX2_EU -cart output/"$name".rom -romtype "$romtype" -script "$(pwd)/probe.tcl" >output/"$name".log 2>&1 || { cat output/"$name".log;rm -rf "$H";exit 1; }
 rm -rf "$H"
}
if [[ "${1:-}" == "--cross" ]]; then
 build cross -DNTSC -DCROSS_SWEEP
 build cross-pal -DCROSS_SWEEP
 build cross-ascii8 -DNTSC -DCROSS_SWEEP -DASCII8
 build cross-disabled -DNTSC -DCROSS_SWEEP -DNO_GLOBAL_OFFSCREEN
 python3 pack_ascii8.py output/cross-ascii8.rom
 run cross 305 cross
 run cross-pal 305 cross
 run cross-ascii8 305 cross-ascii8
 run cross-disabled 305 cross
 exit 0
fi
if [[ "${1:-}" == "--full" ]]; then
 build multi-ntsc -DNTSC
 build full-disabled -DNTSC -DNO_FULL_OFFSCREEN
 run multi-ntsc 321 mixed
 run full-disabled 321 mixed
 exit 0
fi
if [[ "${1:-}" == "--revisit" ]]; then
 build revisit -DNTSC -DPAIR_SWEEP -DREVISIT_SWEEP
 build revisit-disabled -DNTSC -DPAIR_SWEEP -DREVISIT_SWEEP -DNO_OFFSCREEN_ADVANCE
 build revisit-pal -DPAIR_SWEEP -DREVISIT_SWEEP
 build revisit-ascii8 -DNTSC -DPAIR_SWEEP -DREVISIT_SWEEP -DASCII8
 python3 pack_ascii8.py output/revisit-ascii8.rom
 run revisit-pal 305 revisit
 run revisit-ascii8 305 revisit-ascii8
 run revisit 305 revisit
 run revisit-disabled 305 revisit
 exit 0
fi
if [[ "${1:-}" == "--pair" ]]; then
 build pair -DNTSC -DPAIR_SWEEP
 run pair 305 pair
 exit 0
fi
if [[ "${1:-}" == "--middle" ]]; then
 build middle -DNTSC -DMIDDLE_SWEEP
 run middle 305 middle
 exit 0
fi
if [[ "${1:-}" == "--ntsc-long" ]]; then
 build multi-ntsc -DNTSC
 build edges -DNTSC -DEDGE_CASES
 build unions -DNTSC -DUNION_SWEEP
 build middle -DNTSC -DMIDDLE_SWEEP
 run multi-ntsc 1800 mixed
 run edges 305 edges
 run unions 305 unions
 run middle 305 middle
 exit 0
fi
if [[ "${1:-}" == "--ntsc-quick" ]]; then
 build multi-ntsc -DNTSC
 run multi-ntsc 321 mixed
 exit 0
fi
if [[ "${1:-}" == "--quick" ]]; then
 build multi-pal
 build multi-ntsc -DNTSC
 build edges -DNTSC -DEDGE_CASES
 build unions -DNTSC -DUNION_SWEEP
 build middle -DNTSC -DMIDDLE_SWEEP
 run multi-pal 321 mixed
 run multi-ntsc 321 mixed
 run edges 305 edges
 run unions 305 unions
 run middle 305 middle
 exit 0
fi
build clean-disabled-pair -DNTSC -DPAIR_SWEEP -DNO_CLEAN_ADVANCE
build clean-disabled-middle -DNTSC -DMIDDLE_SWEEP -DNO_CLEAN_ADVANCE
build multi-pal
build multi-ntsc -DNTSC
build control-ntsc -DNTSC -DNO_BITMAP
build bad-patch -DNTSC -DBAD_PATCH
build edges -DNTSC -DEDGE_CASES
build unions -DNTSC -DUNION_SWEEP
build middle -DNTSC -DMIDDLE_SWEEP
build pair -DNTSC -DPAIR_SWEEP
build revisit -DNTSC -DPAIR_SWEEP -DREVISIT_SWEEP
build revisit-disabled -DNTSC -DPAIR_SWEEP -DREVISIT_SWEEP -DNO_OFFSCREEN_ADVANCE
build revisit-pal -DPAIR_SWEEP -DREVISIT_SWEEP
build revisit-ascii8 -DNTSC -DPAIR_SWEEP -DREVISIT_SWEEP -DASCII8
python3 pack_ascii8.py output/revisit-ascii8.rom
build full-disabled -DNTSC -DNO_FULL_OFFSCREEN
build cross -DNTSC -DCROSS_SWEEP
build cross-pal -DCROSS_SWEEP
build cross-ascii8 -DNTSC -DCROSS_SWEEP -DASCII8
build cross-disabled -DNTSC -DCROSS_SWEEP -DNO_GLOBAL_OFFSCREEN
python3 pack_ascii8.py output/cross-ascii8.rom
build bad-bounds -DNTSC -DBAD_BOUNDS
build bad-pre -DNTSC -DBAD_PREDEADLINE
build bad-status -DNTSC -DBAD_STATUS_SELECT
build multi-ascii8 -DNTSC -DASCII8
python3 pack_ascii8.py output/multi-ascii8.rom
run multi-pal 1800 mixed
run multi-ntsc 1800 mixed
run control-ntsc 1800 control
run bad-patch 320 mixed
run edges 305 edges
run unions 305 unions
run middle 305 middle
run pair 305 pair
run revisit 305 revisit
run revisit-disabled 305 revisit
run revisit-pal 305 revisit
run revisit-ascii8 305 revisit-ascii8
run full-disabled 321 mixed
run cross 305 cross
run cross-pal 305 cross
run cross-ascii8 305 cross-ascii8
run cross-disabled 305 cross
run bad-bounds 321 mixed
run bad-pre 321 badpre
run bad-status 321 badstatus
run clean-disabled-pair 305 pair
run clean-disabled-middle 305 middle
run multi-ascii8 1800 ascii8
