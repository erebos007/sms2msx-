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
 local rom=$1 name=$2 ticks=$3 profile=$4
 export PROFILE="$profile"
 for pair in START:start_marker TICK:tick_marker PUB:pub_marker FENCE:fence_marker HOLD:hold_marker ADMIT:admit_marker CANCEL:cancel_marker BAND:band_marker SUBMIT:submit_marker COMPLETE:complete_marker CACHE:cache_marker; do
  key=${pair%:*};sym=${pair#*:}
  export "$key=0x$(awk -v sym="$sym" '$1==sym{print substr($3,2)}' output/"$rom".map)"
 done
 export TICKS="$ticks"
 export TRACE="$(realpath -m output/"$name".tsv)" WORLD="$(realpath world.bin)" COLORS="$(realpath colors.bin)" PATTERNS="$(realpath patterns.bin)" SAT="$(realpath sat.bin)" CAPTURE="$(realpath -m output/"$name")"
 H=$(mktemp -d)
 HOME="$H" SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy timeout 120 "$DEVENV/bin/openmsx" -machine C-BIOS_MSX2_EU -cart output/"$rom".rom -romtype Normal -script "$(pwd)/probe.tcl" >output/"$name".log 2>&1 || { cat output/"$name".log;rm -rf "$H";exit 1; }
 rm -rf "$H"
}
build scroll-pal
build scroll-ntsc -DNTSC
build slow-safe -DNTSC -DBANDLINES=32
build bad-fence -DNTSC -DBANDLINES=32 -DBAD_FENCE
run scroll-pal scroll-pal 900 slow
run scroll-ntsc scroll-ntsc 900 slow
run scroll-pal scroll-pal-fast 900 fast
run scroll-ntsc scroll-ntsc-fast 900 fast
run slow-safe slow-safe 240 slow
run bad-fence bad-fence 240 slow
