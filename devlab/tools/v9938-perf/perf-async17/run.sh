#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
DEVENV="${DEVENV:-$(realpath ../DevEnv-v1.1)}"
mkdir -p output
build() {
 local name=$1;shift
 "$DEVENV/bin/z88dk-z80asm" -b -m "$@" -o=output/"$name".rom demo.asm
}
run_case() {
 local rom=$1 name=$2 profile=$3 ticks=$4
 for pair in START:demo_start UPDATE:update_marker ADMIT:admit_marker READY:ready_marker FLIP:flip_marker SUBMIT:submit_marker COMPLETE:complete_marker; do
  key=${pair%:*};sym=${pair#*:}
  export "$key=0x$(awk -v sym="$sym" '$1==sym{print substr($3,2)}' output/"$rom".map)"
 done
 export PROFILE="$profile" TICKS="$ticks"
 export TRACE="$(realpath -m output/"$name".tsv)" BACKGROUND="$(realpath background.bin)" ATLAS="$(realpath atlas.bin)" CAPTURE="$(realpath -m output/"$name".bin)"
 H=$(mktemp -d)
 HOME="$H" SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy timeout 90 "$DEVENV/bin/openmsx" -machine C-BIOS_MSX2_EU -cart output/"$rom".rom -romtype Normal -script "$(pwd)/probe.tcl" >output/"$name".log 2>&1 || { cat output/"$name".log;rm -rf "$H";exit 1; }
 rm -rf "$H"
}
if [[ ${1:-} != --reuse && ${1:-} != --extra ]]; then
 python3 demo_assets.py
 build pixel-courier-async-pal
 build pixel-courier-async-ntsc -DNTSC
 build bad-early-ready -DNTSC -DEARLY_READY
 build bad-skip-sim -DNTSC -DSKIP_SIM
fi
if [[ ${1:-} != --extra ]]; then
 for standard in pal ntsc; do
  rom="pixel-courier-async-$standard"
  run_case "$rom" "$rom" stress 240
 done
 run_case bad-early-ready bad-early-ready stress 240
 run_case bad-skip-sim bad-skip-sim stress 240
fi
for standard in pal ntsc; do
 rom="pixel-courier-async-$standard"
 run_case "$rom" "$rom-baseline" baseline 240
 run_case "$rom" "$rom-repeat" stress 720
done
