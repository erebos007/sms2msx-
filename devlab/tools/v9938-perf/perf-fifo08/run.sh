#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
DEVENV="${DEVENV:-$(realpath ../DevEnv-v1.1)}"
python3 generate.py
mkdir -p output
for mode in ${MODES:-frame eager sliced paced64 paced256}; do
 for cap in 4 8; do
  for burst in 1 4 8; do
   for work in 64 1024; do
    name="${mode}_c${cap}_b${burst}_w${work}"
    out="output/$name"
    flags=(-DSCHEDULE -DGUARDED -DSTRESS -DSCROLL -DDEFER_PENDING -DCAPACITY="$cap" -DBURST="$burst" -DWORK_COUNT="$work")
    case "$mode" in frame) flags+=(-DFRAME_PUMP);; sliced) flags+=(-DSLICED);; paced64) flags+=(-DSLICED -DPACED -DIDLE_WORK=64);; paced256) flags+=(-DSLICED -DPACED -DIDLE_WORK=256);; esac
    "$DEVENV/bin/z88dk-z80asm" -b -m "${flags[@]}" -o="$out.rom" clock.asm
    for pair in FRAME:frame_marker LINE:line_marker CMD:cmd_marker ARM:arm_marker FAULT:fault_marker DEFER:defer_marker DONE:done ENQUEUE:enqueue_marker SUBMIT:submit_marker FULL:full_marker; do
     key=${pair%:*}; sym=${pair#*:}
     export "$key=0x$(awk -v sym="$sym" '$1==sym{print substr($3,2)}' "$out.map")"
    done
    export TRACE="$(realpath -m "$out.tsv")"
    H=$(mktemp -d)
    HOME="$H" SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy timeout 30 "$DEVENV/bin/openmsx" -machine C-BIOS_MSX2_EU -cart "$out.rom" -romtype Normal -script "$(pwd)/probe.tcl" >"$out.log" 2>&1 || { cat "$out.log"; rm -rf "$H"; exit 1; }
    rm -rf "$H"
   done
  done
 done
done
