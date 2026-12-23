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
 local rom=$1 ticks=$2 profile=$3 name=${4:-$1}
 for pair in START:start_marker TICK:tick_marker PUB:pub_marker FENCE:fence_marker HOLD:hold_marker ADMIT:admit_marker CANCEL:cancel_marker BAND:band_marker SUBMIT:submit_marker COMPLETE:complete_marker CACHE:cache_marker LINE:line_marker TOP:top_marker; do
  key=${pair%:*};sym=${pair#*:}
  export "$key=0x$(awk -v sym="$sym" '$1==sym{print substr($3,2)}' output/"$rom".map)"
 done
 export TICKS="$ticks" PROFILE="$profile"
 export TRACE="$(realpath -m output/"$name".tsv)" ATLAS="$(realpath world.bin)" MAP="$(realpath map.bin)" COLORS="$(realpath colors.bin)" PATTERNS="$(realpath patterns.bin)" SAT="$(realpath sat.bin)" CAPTURE="$(realpath -m output/"$name")"
 H=$(mktemp -d)
 HOME="$H" SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy timeout 180 "$DEVENV/bin/openmsx" -machine C-BIOS_MSX2_EU -cart output/"$rom".rom -romtype Normal -script "$(pwd)/probe.tcl" >output/"$name".log 2>&1 || { cat output/"$name".log;rm -rf "$H";exit 1; }
 rm -rf "$H"
}
if [[ ${1:-} != --replay ]]; then
 build stream-pal
 build stream-ntsc -DNTSC
 build heavy-ntsc -DNTSC -DHEAVY
 build bad-split -DNTSC -DBAD_SPLIT
 run stream-pal 2400 normal
 run stream-ntsc 2400 normal
 run heavy-ntsc 600 stress
 run bad-split 240 normal
fi
# Matched stress input route on nominal executable; no extra compilation.
run stream-ntsc 600 stress stream-ntsc-control
