#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
DEVENV="${DEVENV:-$(realpath ../DevEnv-v1.1)}"
python3 generate.py
for variant in normal drop mask longdi drop_defer mask_defer longdi_defer drop_pending mask_pending longdi_pending normal_pending control; do
 flags=(-DLIMIT=530 -DSCHEDULE -DGUARDED -DSTRESS -DSCROLL)
 case "$variant" in
  drop) flags+=(-DDROP_ONCE);;
  mask) flags+=(-DMASK_SOURCE);;
  longdi) flags+=(-DBROKEN_LONG_DI);;
  drop_defer) flags+=(-DDROP_ONCE -DDEFER_ALL);;
  mask_defer) flags+=(-DMASK_SOURCE -DDEFER_ALL);;
  longdi_defer) flags+=(-DBROKEN_LONG_DI -DDEFER_ALL);;
  drop_pending) flags+=(-DDROP_ONCE -DDEFER_PENDING);;
  mask_pending) flags+=(-DMASK_SOURCE -DDEFER_PENDING);;
  longdi_pending) flags+=(-DBROKEN_LONG_DI -DDEFER_PENDING);;
  normal_pending|control) flags+=(-DDEFER_PENDING);;
 esac
 "$DEVENV/bin/z88dk-z80asm" -b -m "${flags[@]}" -o="$variant.rom" clock.asm
 for pair in FRAME:frame_marker LINE:line_marker CMD:cmd_marker ARM:arm_marker FAULT:fault_marker DEFER:defer_marker DONE:done; do
   key=${pair%:*}; sym=${pair#*:}
   export "$key=0x$(awk -v sym="$sym" '$1==sym{print substr($3,2)}' "$variant.map")"
 done
 unset INJECT CONTROL
 if [[ $variant == drop* ]]; then export INJECT=0x$(awk '$1=="drop_marker"{print substr($3,2)}' "$variant.map"); fi
 if [[ $variant == mask* ]]; then export INJECT=0x$(awk '$1=="inject_marker"{print substr($3,2)}' "$variant.map"); fi
 if [[ $variant == longdi* ]]; then export INJECT=0x$(awk '$1=="long_marker"{print substr($3,2)}' "$variant.map"); fi
 if [[ $variant == control ]]; then export CONTROL=1; fi
 export TRACE="$(realpath -m "$variant.tsv")"
 H=$(mktemp -d)
 HOME="$H" SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy timeout 60 "$DEVENV/bin/openmsx" -machine C-BIOS_MSX2_EU -cart "$variant.rom" -romtype Normal -script "$(pwd)/probe.tcl" >"$variant.log" 2>&1 || { cat "$variant.log"; rm -rf "$H"; exit 1; }
 rm -rf "$H"
done
python3 validate.py
