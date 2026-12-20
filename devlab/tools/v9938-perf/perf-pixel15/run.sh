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
 "$DEVENV/bin/z88dk-z80asm" -b -m -DLIMIT=60 -DSCHEDULE -DGUARDED -DSTRESS -DDEFER_PENDING "$@" -o="$out.rom" clock.asm
 for pair in INIT:start_marker FRAME:frame_marker LINE:line_marker CMD:cmd_marker ARM:arm_marker FAULT:fault_marker DONE:done START:start_render SUBMIT:submit_marker READY:ready_marker FLIP:flip_marker HIT:hit_marker SPRITE:sprite_marker CELL:cell_marker PREPBEGIN:prepare_begin PREPEND:prepare_end SIM:sim_marker BEFORE:before_vdp; do
   key=${pair%:*}; sym=${pair#*:}
   export "$key=0x$(awk -v sym="$sym" '$1==sym{print substr($3,2)}' "$out.map")"
 done
 unset EXTERNAL
 addr=$(awk '$1=="external_marker"{print substr($3,2)}' "$out.map")
 if [[ -n "$addr" ]]; then export EXTERNAL="0x$addr"; fi
 export ORACLE="$(realpath "$PROFILE.bin")" RAW="$(realpath "$PROFILE.raw")"
 export TRACE="$(realpath -m "$out.tsv")"
 H=$(mktemp -d)
 HOME="$H" SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy timeout 30 "$DEVENV/bin/openmsx" -machine C-BIOS_MSX2_EU -cart "$out.rom" -romtype Normal -script "$(pwd)/probe.tcl" >"$out.log" 2>&1 || { cat "$out.log"; rm -rf "$H"; exit 1; }
 rm -rf "$H"
}
if [[ "${NARROW_ONLY:-0}" != 1 ]]; then
for profile in ${PROFILES:-sparse overlap dense mixed}; do
 for threshold in ${THRESHOLDS:-0 4 8 12 17}; do
   export PROFILE=$profile CLUSTERED=0 RBASE=0xc100 NB=16
   flags=("-D${profile^^}")
   [[ "$profile" = mixed ]] && flags+=(-DSPARSE)
   run "${profile}_t$threshold" "${flags[@]}" -DWORK_COUNT=64 -DTHRESHOLD="$threshold"
 done
done
if [[ "${QUICK:-0}" == 1 ]]; then
 export PROFILE=oddedge CLUSTERED=0 RBASE=0xc100 NB=16
 run oddedge_t12 -DEDGE -DODD_EDGE -DWORK_COUNT=64 -DTHRESHOLD=12
 run oddedge_logical_t12 -DEDGE -DODD_EDGE -DWORK_COUNT=64 -DTHRESHOLD=12 -DALL_LOGICAL
 exit
fi
export PROFILE=edge CLUSTERED=0 RBASE=0xc100 NB=16
run edge_t12 -DEDGE -DWORK_COUNT=64 -DTHRESHOLD=12
run edge_t17 -DEDGE -DWORK_COUNT=64 -DTHRESHOLD=17
for profile in oddsparse oddmixed oddedge; do
 export PROFILE=$profile CLUSTERED=0 RBASE=0xc100 NB=16
 case "$profile" in
 oddsparse) flags=(-DSPARSE -DODD);;
 oddmixed) flags=(-DSPARSE -DMIXED -DODD);;
 oddedge) flags=(-DEDGE -DODD_EDGE);;
 esac
 for threshold in 0 8 12 17; do
   run "${profile}_t$threshold" "${flags[@]}" -DWORK_COUNT=64 -DTHRESHOLD="$threshold"
   run "${profile}_logical_t$threshold" "${flags[@]}" -DWORK_COUNT=64 -DTHRESHOLD="$threshold" -DALL_LOGICAL
 done
done
export PROFILE=oddedge
run bad_edge -DEDGE -DODD_EDGE -DWORK_COUNT=64 -DTHRESHOLD=12 -DBAD_EDGE
export PROFILE=sparse CLUSTERED=0 RBASE=0xc800 NB=16
run relocated -DSPARSE -DWORK_COUNT=64 -DTHRESHOLD=8 -DRBASE=0xc800
run invalidate -DSPARSE -DWORK_COUNT=64 -DTHRESHOLD=8 -DRBASE=0xc800 -DINVALIDATE
run bad_invalidate -DSPARSE -DWORK_COUNT=64 -DTHRESHOLD=8 -DRBASE=0xc800 -DINVALIDATE -DBAD_INVALIDATE
export RBASE=0xc100
run bad_footprint -DSPARSE -DWORK_COUNT=64 -DTHRESHOLD=8 -DBAD_OLD
run bad_cov_page -DSPARSE -DWORK_COUNT=64 -DTHRESHOLD=12 -DBAD_COV_PAGE
export PROFILE=mixed
run switching -DSPARSE -DMIXED -DWORK_COUNT=64 -DTHRESHOLD=12 -DSWITCH_POLICY
export PROFILE=sparse
run bad_erase -DSPARSE -DWORK_COUNT=64 -DTHRESHOLD=8 -DBAD_ERASE
export CLUSTERED=1
run clustered -DSPARSE -DWORK_COUNT=64 -DTHRESHOLD=8 -DCLUSTER
fi
for profile in oddsparse oddmixed oddedge; do
 export PROFILE=$profile CLUSTERED=0 RBASE=0xc100 NB=16
 case "$profile" in
 oddsparse) flags=(-DSPARSE -DODD);;
 oddmixed) flags=(-DSPARSE -DMIXED -DODD);;
 oddedge) flags=(-DEDGE -DODD_EDGE);;
 esac
 for threshold in 8 12; do
   for narrow in 4 8 16; do
    run "${profile}_n${narrow}_t$threshold" "${flags[@]}" -DWORK_COUNT=64 -DTHRESHOLD="$threshold" -DNARROW="$narrow"
   done
 done
done
