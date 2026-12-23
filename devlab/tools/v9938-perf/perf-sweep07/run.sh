#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
DEVENV="${DEVENV:-$(realpath ../DevEnv-v1.1)}"
python3 generate.py
mkdir -p output
run() {
 local name=$1; shift
 local out="output/$name"
 "$DEVENV/bin/z88dk-z80asm" -b -m -DLIMIT=90 -DSCHEDULE -DGUARDED -DSTRESS -DSCROLL -DDEFER_PENDING "$@" -o="$out.rom" clock.asm
 unset INJECT MASKEND
 for pair in FRAME:frame_marker LINE:line_marker CMD:cmd_marker ARM:arm_marker FAULT:fault_marker DEFER:defer_marker DONE:done QBEGIN:quota_begin QEND:quota_end IRQ:irq IRQEND:irq_end INJECT:long_marker MASKEND:mask_end; do
   key=${pair%:*}; sym=${pair#*:}
   addr=$(awk -v sym="$sym" '$1==sym{print substr($3,2)}' "$out.map")
   if [[ -n "$addr" ]]; then export "$key=0x$addr"; fi
 done
 export TRACE="$(realpath -m "$out.tsv")"
 H=$(mktemp -d)
 HOME="$H" SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy timeout 30 "$DEVENV/bin/openmsx" -machine C-BIOS_MSX2_EU -cart "$out.rom" -romtype Normal -script "$(pwd)/probe.tcl" >"$out.log" 2>&1 || { cat "$out.log"; rm -rf "$H"; exit 1; }
 rm -rf "$H"
}
if [[ "${1:-}" != chunked && "${1:-}" != saturation ]]; then
run normal
run unchecked -DNO_MONITOR
for phase in 0 300 700 1100 1500 2000; do
 for duration in 30 120 400 900 1800 3000 5500; do
   run "p${phase}_d${duration}" -DSWEEP_DI -DPHASE="$phase" -DDURATION="$duration"
 done
done
fi
if [[ "${1:-}" != raw && "${1:-}" != saturation ]]; then
for phase in 0 300 700 1100 1500 2000; do
 for duration in 30 120 400 900 1800 3000 5500; do
   run "c${phase}_d${duration}" -DSWEEP_DI -DCHUNKED_DI -DPHASE="$phase" -DDURATION="$duration"
 done
done
fi
if [[ "${1:-}" != raw && "${1:-}" != chunked ]]; then
 for work in 900 1800 3000 5500; do
  run "s$work" -DWORK_COUNT="$work"
 done
fi
