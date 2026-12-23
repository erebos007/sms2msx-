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
 for pair in START:start_marker TICK:tick_marker PUB:pub_marker FENCE:fence_marker HOLD:hold_marker ADMIT:admit_marker CANCEL:cancel_marker BAND:band_marker SUBMIT:submit_marker COMPLETE:complete_marker CACHE:cache_marker LINE:line_marker TOP:top_marker OVSTAGE:ov_stage_marker OVBEGIN:ov_begin_marker OVDONE:ov_done_marker OVDROP:stage_drop_marker; do
  key=${pair%:*};sym=${pair#*:}
  export "$key=0x$(awk -v sym="$sym" '$1==sym{print substr($3,2)}' output/"$name".map)"
 done
 local romtype=Normal
 if [[ "$profile" == ascii8 ]]; then
  romtype=ASCII8
  export BANK="0x$(awk '$1=="bank_load_marker"{print substr($3,2)}' output/"$name".map)"
 fi
 export TICKS="$ticks" PROFILE="$profile"
 export TRACE="$(realpath -m output/"$name".tsv)" ATLAS="$(realpath world.bin)" MAP="$(realpath map.bin)" COLORS="$(realpath colors.bin)" PATTERNS="$(realpath patterns.bin)" SAT="$(realpath sat.bin)" BITMAP="$(realpath bitmap.bin)" CAPTURE="$(realpath -m output/"$name")"
 H=$(mktemp -d)
 HOME="$H" SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy timeout 180 "$DEVENV/bin/openmsx" -machine C-BIOS_MSX2_EU -cart output/"$name".rom -romtype "$romtype" -script "$(pwd)/probe.tcl" >output/"$name".log 2>&1 || { cat output/"$name".log;rm -rf "$H";exit 1; }
 rm -rf "$H"
}
build mixed-pal
build mixed-ntsc -DNTSC
build control-ntsc -DNTSC -DNO_BITMAP
build bad-patch -DNTSC -DBAD_PATCH
build mixed-ascii8 -DNTSC -DASCII8
python3 pack_ascii8.py output/mixed-ascii8.rom
run mixed-pal 1800 mixed
run mixed-ntsc 1800 mixed
run control-ntsc 1800 control
run bad-patch 320 mixed
run mixed-ascii8 1800 ascii8
