#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
DEVENV="${DEVENV:-$(realpath ../DevEnv-v1.1)}"
python3 generate.py
python3 scene.py
mkdir -p output
run() {
 local name=$1; shift
 local out="output/$name"
 "$DEVENV/bin/z88dk-z80asm" -b -m -DLIMIT=120 -DSCHEDULE -DGUARDED -DSTRESS -DDEFER_PENDING -DLATEST "$@" -o="$out.rom" clock.asm
 for pair in INIT:start_marker FRAME:frame_marker LINE:line_marker CMD:cmd_marker ARM:arm_marker FAULT:fault_marker DONE:done START:start_render SUBMIT:submit_marker READY:ready_marker FLIP:flip_marker HIT:hit_marker SPRITE:sprite_marker; do
   key=${pair%:*}; sym=${pair#*:}
   export "$key=0x$(awk -v sym="$sym" '$1==sym{print substr($3,2)}' "$out.map")"
 done
 unset EXTERNAL
 addr=$(awk '$1=="external_marker"{print substr($3,2)}' "$out.map")
 if [[ -n "$addr" ]]; then export EXTERNAL="0x$addr"; fi
 export TRACE="$(realpath -m "$out.tsv")"
 H=$(mktemp -d)
 HOME="$H" SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy timeout 30 "$DEVENV/bin/openmsx" -machine C-BIOS_MSX2_EU -cart "$out.rom" -romtype Normal -script "$(pwd)/probe.tcl" >"$out.log" 2>&1 || { cat "$out.log"; rm -rf "$H"; exit 1; }
 rm -rf "$H"
}
if [[ "${1:-}" != external ]]; then
for profile in sparse mixed dense; do
 for mode in full dirty; do
  for height in 16 32; do
   for work in 64 256; do
    export BH=$height NB=4 PROFILE=$profile
    flags=(-DBANDS=4 -DBANDHEIGHT="$height" -DWORK_COUNT="$work" "-D${profile^^}")
    if [[ $mode == dirty ]]; then flags+=(-DDIRTY); fi
    run "${profile}_${mode}_h${height}_w${work}" "${flags[@]}"
   done
  done
 done
done
export BH=16 NB=4 PROFILE=sparse
run bad_shared -DBANDS=4 -DBANDHEIGHT=16 -DWORK_COUNT=64 -DSPARSE -DDIRTY -DBAD_SHARED
run bad_sat -DBANDS=4 -DBANDHEIGHT=16 -DWORK_COUNT=64 -DSPARSE -DDIRTY -DBAD_SAT
fi
export BH=16 NB=4 PROFILE=sparse
run external -DBANDS=4 -DBANDHEIGHT=16 -DWORK_COUNT=64 -DSPARSE -DDIRTY -DEXTERNAL_WRITE
run bad_invalidate -DBANDS=4 -DBANDHEIGHT=16 -DWORK_COUNT=64 -DSPARSE -DDIRTY -DEXTERNAL_WRITE -DBAD_INVALIDATE
