#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
DEVENV="${DEVENV:-$(realpath ../DevEnv-v1.1)}"
for hz in 50 60; do
 machine=C-BIOS_MSX2
 [[ $hz != 50 ]] || machine=C-BIOS_MSX2_EU
 for line in 0 52 104 156 192 208 212 240 250 255; do
  name="sweep-$hz-$line"
  "$DEVENV/bin/z88dk-z80asm" -b -m -DLINE="$line" -o="$name.rom" clock.asm
  for pair in FRAME:frame_marker LINE:line_marker DONE:done; do
   key=${pair%:*}; sym=${pair#*:}
   export "$key=0x$(awk -v sym="$sym" '$1==sym{print substr($3,2)}' "$name.map")"
  done
  export TRACE="$(realpath -m "$name.tsv")"
  H=$(mktemp -d)
  HOME="$H" SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy timeout 60 "$DEVENV/bin/openmsx" -machine "$machine" -cart "$name.rom" -romtype Normal -script "$(pwd)/probe.tcl" >"$name.log" 2>&1 || { cat "$name.log"; rm -rf "$H"; exit 1; }
  rm -rf "$H"
 done
done
python3 sweep.py
