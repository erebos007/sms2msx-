#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
DEVENV="${DEVENV:-$(realpath ../DevEnv-v1.1)}"
python3 generate.py
mkdir -p output
run() {
 local name=$1;shift
 "$DEVENV/bin/z88dk-z80asm" -b -m "$@" -o=output/"$name".rom bench.asm
 for pair in CASE:case_marker PLAN:plan_marker BEFORE:before_marker SUBMIT:submit_marker COMPLETE:complete_marker FINAL:final_marker DONE:done_marker BBASE:BBASE; do
  key=${pair%:*};sym=${pair#*:}
  export "$key=0x$(awk -v sym="$sym" '$1==sym{print substr($3,2)}' output/"$name".map)"
 done
 export TRACE="$(realpath -m output/"$name".tsv)" INITIAL="$(realpath initial.bin)" EXPECTED="$(realpath expected.bin)" STEPS="$(realpath steps.bin)"
 H=$(mktemp -d)
 HOME="$H" SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy timeout 60 "$DEVENV/bin/openmsx" -machine C-BIOS_MSX2_EU -cart "output/$name.rom" -romtype Normal -script "$(pwd)/probe.tcl" >"output/$name.log" 2>&1 || { cat "output/$name.log";rm -rf "$H";exit 1; }
 rm -rf "$H"
}
run native
run relocated -DBBASE=0xc800
run bad_dir -DBAD_DIR
run bad_trans -DBAD_TRANS
