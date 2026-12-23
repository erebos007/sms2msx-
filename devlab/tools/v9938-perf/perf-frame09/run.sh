#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
DEVENV="${DEVENV:-$(realpath ../DevEnv-v1.1)}"
python3 generate.py
mkdir -p output
run() {
 local name=$1; shift
 local out="output/$name"
 "$DEVENV/bin/z88dk-z80asm" -b -m -DLIMIT=120 -DSCHEDULE -DGUARDED -DSTRESS -DDEFER_PENDING "$@" -o="$out.rom" clock.asm
 for pair in INIT:start_marker FRAME:frame_marker LINE:line_marker CMD:cmd_marker ARM:arm_marker FAULT:fault_marker DONE:done START:start_render SUBMIT:submit_marker READY:ready_marker FLIP:flip_marker; do
   key=${pair%:*}; sym=${pair#*:}
   export "$key=0x$(awk -v sym="$sym" '$1==sym{print substr($3,2)}' "$out.map")"
 done
 export TRACE="$(realpath -m "$out.tsv")"
 H=$(mktemp -d)
 HOME="$H" SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy timeout 30 "$DEVENV/bin/openmsx" -machine C-BIOS_MSX2_EU -cart "$out.rom" -romtype Normal -script "$(pwd)/probe.tcl" >"$out.log" 2>&1 || { cat "$out.log"; rm -rf "$H"; exit 1; }
 rm -rf "$H"
}
for mode in oldest latest; do
 for bands in 1 4; do
  for height in 8 16 32; do
   for work in 64 256; do
    export BH=$height NB=$bands
    flags=(-DBANDS="$bands" -DBANDHEIGHT="$height" -DWORK_COUNT="$work")
    if [[ $mode == latest ]]; then flags+=(-DLATEST); fi
    run "${mode}_b${bands}_h${height}_w${work}" "${flags[@]}"
   done
  done
 done
done
export BH=16 NB=4
run bad_ready -DBANDS=4 -DBANDHEIGHT=16 -DWORK_COUNT=64 -DLATEST -DBAD_READY
run bad_front -DBANDS=4 -DBANDHEIGHT=16 -DWORK_COUNT=64 -DLATEST -DBAD_FRONT
