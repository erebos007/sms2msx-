#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
DEVENV="${DEVENV:-$(realpath ../DevEnv-v1.1)}"
for hz in 60 50; do
 machine=C-BIOS_MSX2
 [[ $hz != 50 ]] || machine=C-BIOS_MSX2_EU
 for work in 0 400 1000 2500; do
 for variant in coupled blocking async native_blocking native_async native_early native_vblank overload broken broken_r15; do
  [[ $variant != broken && $variant != broken_r15 || ( $hz == 60 && $work == 0 ) ]] || continue
  [[ $work != 2500 || $variant == overload ]] || continue
  [[ $variant != overload || $work == 2500 ]] || continue
  flags=(-DREFRESH=$hz -DWORK_LOOPS=$work)
  case "$variant" in
   coupled) flags+=(-DCOUPLED -DBLOCKING);;
   blocking) flags+=(-DBLOCKING);;
   native_blocking) flags+=(-DNATIVE_IRQ -DBLOCKING);;
   native_async) flags+=(-DNATIVE_IRQ);;
   native_early) flags+=(-DNATIVE_IRQ -DEARLY_FLIP);;
   native_vblank) flags+=(-DNATIVE_IRQ -DIRQ_FLIP);;
   overload) flags+=(-DNATIVE_IRQ -DOVERLOAD);;
   broken) flags+=(-DBROKEN_LATCH);;
   broken_r15) flags+=(-DBROKEN_R15);;
  esac
  name="$variant-$hz-$work"
  "$DEVENV/bin/z88dk-z80asm" -b -m "${flags[@]}" -o="$name.rom" irq.asm
  for pair in IRQ:irq_marker VBLANK:vblank_marker AUDIO:audio_marker LOGIC:logic_marker SUBMIT:submit_marker COMMIT:commit_marker DONE:done SUBMIT_DI:submit_di SUBMIT_EI:submit_ei POLL_DI:poll_di POLL_EI:poll_ei COMMIT_DI:commit_di COMMIT_EI:commit_ei; do
   key=${pair%:*}; sym=${pair#*:}
   export "$key=0x$(awk -v sym="$sym" '$1==sym{print substr($3,2)}' "$name.map")"
  done
  unset NATIVE_ENTER NATIVE_EXIT
  if grep -q '^native_irq ' "$name.map"; then
   export NATIVE_ENTER=0x$(awk '$1=="native_irq"{print substr($3,2)}' "$name.map")
   export NATIVE_EXIT=0x$(awk '$1=="native_exit"{print substr($3,2)}' "$name.map")
  fi
  export TRACE="$(realpath -m "$name.tsv")"
  H=$(mktemp -d)
  HOME="$H" SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy timeout 60 "$DEVENV/bin/openmsx" -machine "$machine" -cart "$name.rom" -romtype Normal -script "$(pwd)/probe.tcl" >"$name.log" 2>&1 || { cat "$name.log"; rm -rf "$H"; exit 1; }
  rm -rf "$H"
 done
 done
done
python3 validate.py
