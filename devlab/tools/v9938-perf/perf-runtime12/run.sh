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
 "$DEVENV/bin/z88dk-z80asm" -b -m -DLIMIT=60 -DSCHEDULE -DGUARDED -DSTRESS -DDEFER_PENDING -DLATEST "$@" -o="$out.rom" clock.asm
 for pair in INIT:start_marker FRAME:frame_marker LINE:line_marker CMD:cmd_marker ARM:arm_marker FAULT:fault_marker DONE:done START:start_render SUBMIT:submit_marker READY:ready_marker FLIP:flip_marker HIT:hit_marker SPRITE:sprite_marker CELL:cell_marker PREPBEGIN:prepare_begin PREPEND:prepare_end; do
   key=${pair%:*}; sym=${pair#*:}
   export "$key=0x$(awk -v sym="$sym" '$1==sym{print substr($3,2)}' "$out.map")"
 done
 unset EXTERNAL
 addr=$(awk '$1=="external_marker"{print substr($3,2)}' "$out.map")
 if [[ -n "$addr" ]]; then export EXTERNAL="0x$addr"; fi
 export ORACLE="$(realpath "$PROFILE.bin")"
 export TRACE="$(realpath -m "$out.tsv")"
 H=$(mktemp -d)
 HOME="$H" SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy timeout 30 "$DEVENV/bin/openmsx" -machine C-BIOS_MSX2_EU -cart "$out.rom" -romtype Normal -script "$(pwd)/probe.tcl" >"$out.log" 2>&1 || { cat "$out.log"; rm -rf "$H"; exit 1; }
 rm -rf "$H"
}
for profile in sparse overlap dense; do
 for mode in ${MODES:-full dirty adapt9 model footprint}; do
  for work in 64 256; do
   export PROFILE=$profile CLUSTERED=0
   if [[ $mode == full ]]; then export NB=1; else export NB=16; fi
   flags=(-DBANDS="$NB" -DWORK_COUNT="$work" "-D${profile^^}")
   if [[ $mode != full ]]; then flags+=(-DDIRTY); fi
   if [[ $mode == adapt* ]]; then flags+=(-DADAPTIVE -DTHRESHOLD="${mode#adapt}"); fi
   if [[ $mode == footprint ]]; then flags+=(-DADAPTIVE -DFOOTPRINT -DTHRESHOLD=8); fi
   if [[ $mode == model ]]; then overhead=6; [[ $work == 256 ]] && overhead=17; flags+=(-DADAPTIVE -DCOST_MODEL -DOVERHEAD="$overhead"); fi
   run "${profile}_${mode}_w${work}" "${flags[@]}"
  done
 done
done
export PROFILE=overlap NB=16 CLUSTERED=1
run clustered -DBANDS=16 -DWORK_COUNT=64 -DOVERLAP -DDIRTY -DCLUSTER
export CLUSTERED=0
run bad_erase -DBANDS=16 -DWORK_COUNT=64 -DOVERLAP -DDIRTY -DBAD_ERASE
run bad_shared -DBANDS=16 -DWORK_COUNT=64 -DOVERLAP -DDIRTY -DBAD_SHARED
export PROFILE=sparse NB=16 CLUSTERED=0
run bad_footprint -DBANDS=16 -DWORK_COUNT=64 -DSPARSE -DDIRTY -DADAPTIVE -DFOOTPRINT -DTHRESHOLD=8 -DBAD_OLD
