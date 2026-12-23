#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
DEVENV="${DEVENV:-$(realpath ../DevEnv-v1.1)}"
python3 demo_assets.py
mkdir -p output
run() {
 local name=$1;shift
 "$DEVENV/bin/z88dk-z80asm" -b -m "$@" -o=output/"$name".rom demo.asm
 for pair in START:demo_start UPDATE:update_marker READY:ready_marker FLIP:flip_marker; do
  key=${pair%:*};sym=${pair#*:}
  export "$key=0x$(awk -v sym="$sym" '$1==sym{print substr($3,2)}' output/"$name".map)"
 done
 export TRACE="$(realpath -m output/"$name".tsv)" BACKGROUND="$(realpath background.bin)" ATLAS="$(realpath atlas.bin)" CAPTURE="$(realpath -m output/"$name".bin)"
 H=$(mktemp -d)
 HOME="$H" SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy timeout 30 "$DEVENV/bin/openmsx" -machine C-BIOS_MSX2_EU -cart output/"$name".rom -romtype Normal -script "$(pwd)/demo_probe.tcl" >output/"$name".log 2>&1 || { cat output/"$name".log;rm -rf "$H";exit 1; }
 rm -rf "$H"
}
run pixel-courier
run pixel-courier-ntsc -DNTSC
