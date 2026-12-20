#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
DEVENV="${DEVENV:-$(realpath ../DevEnv-v1.1)}"
python3 generate.py
for variant in nearest optimized nominal ntsc stress stress_ntsc scroll guarded_scroll broken broken_scroll; do
 machine=C-BIOS_MSX2_EU
 flags=(-DLIMIT=530 -DSCHEDULE -DSCHEDLEN=313)
 case "$variant" in
  optimized) flags+=(-DOPTIMIZED);;
  nominal) flags=(-DLIMIT=530 -DSCHEDULE -DSCHEDLEN=6 -DNOMINAL);;
  ntsc) machine=C-BIOS_MSX2; flags=(-DLIMIT=530);;
  stress) flags+=(-DOPTIMIZED -DSTRESS);;
  scroll) flags+=(-DOPTIMIZED -DSTRESS -DSCROLL);;
  guarded_scroll) flags+=(-DGUARDED -DSTRESS -DSCROLL);;
  broken_scroll) flags+=(-DOPTIMIZED -DSTRESS -DSCROLL -DBROKEN_SCROLL);;
  stress_ntsc) machine=C-BIOS_MSX2; flags=(-DLIMIT=530 -DSTRESS);;
  broken) flags+=(-DOPTIMIZED -DSTRESS -DBROKEN_LONG_DI);;
 esac
 "$DEVENV/bin/z88dk-z80asm" -b -m "${flags[@]}" -o="$variant.rom" clock.asm
 for pair in FRAME:frame_marker LINE:line_marker DONE:done; do
   key=${pair%:*}; sym=${pair#*:}
   export "$key=0x$(awk -v sym="$sym" '$1==sym{print substr($3,2)}' "$variant.map")"
 done
 unset CMD
 if grep -q '^cmd_marker ' "$variant.map"; then
  export CMD=0x$(awk '$1=="cmd_marker"{print substr($3,2)}' "$variant.map")
 fi
 export TRACE="$(realpath -m "$variant.tsv")"
 H=$(mktemp -d)
 HOME="$H" SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy timeout 60 "$DEVENV/bin/openmsx" -machine "$machine" -cart "$variant.rom" -romtype Normal -script "$(pwd)/probe.tcl" >"$variant.log" 2>&1 || { cat "$variant.log"; rm -rf "$H"; exit 1; }
 rm -rf "$H"
done
python3 validate.py
