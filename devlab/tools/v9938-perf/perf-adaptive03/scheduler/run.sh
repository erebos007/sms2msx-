#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
DEVENV="${DEVENV:-$(realpath ../../DevEnv-v1.1)}"
python3 generate.py
for variant in serial queue broken; do
 flags=()
 [[ $variant == serial ]] || flags+=(-DQUEUED)
 [[ $variant != broken ]] || flags+=(-DBROKEN_FENCE)
 "$DEVENV/bin/z88dk-z80asm" -b -m "${flags[@]}" -o="$variant.rom" scheduler.asm
 export BEFORE=0x$(awk '$1=="before_op"{print substr($3,2)}' "$variant.map")
 export AFTER=0x$(awk '$1=="after_op"{print substr($3,2)}' "$variant.map")
 export DONE=0x$(awk '$1=="done"{print substr($3,2)}' "$variant.map")
 for profile in 0 1; do
  export TRACE="$(realpath -m "$variant-$profile.tsv")"
  H=$(mktemp -d)
  NO_WATCH=$profile HOME="$H" SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy timeout 60 "$DEVENV/bin/openmsx" -machine C-BIOS_MSX2 -cart "$variant.rom" -romtype Normal -script "$(pwd)/probe.tcl" >"$variant-$profile.log" 2>&1 || { cat "$variant-$profile.log"; rm -rf "$H"; exit 1; }
  rm -rf "$H"
 done
done
python3 validate.py
