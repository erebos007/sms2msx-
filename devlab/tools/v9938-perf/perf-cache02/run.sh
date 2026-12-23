#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
DEVENV="${DEVENV:-$(realpath ../DevEnv-v1.1)}"
python3 generate.py
for variant in base cached v2 fast_base v3 broken_wrap broken_external; do
  flags=()
  [[ $variant == base || $variant == fast_base ]] || flags+=(-DCACHE_ENABLED)
  case "$variant" in
    v2) flags+=(-DCACHE_V2);;
    fast_base) flags+=(-DFAST_ADDRESS);;
    v3) flags+=(-DCACHE_V2 -DFAST_ADDRESS);;
    broken_wrap) flags+=(-DCACHE_V2 -DBROKEN_WRAP);;
    broken_external) flags+=(-DCACHE_V2 -DBROKEN_EXTERNAL);;
  esac
  "$DEVENV/bin/z88dk-z80asm" -b -m "${flags[@]}" -o="$variant.rom" cache.asm
  export BEFORE=0x$(awk '$1=="before_op"{print substr($3,2)}' "$variant.map")
  export AFTER=0x$(awk '$1=="after_op"{print substr($3,2)}' "$variant.map")
  export DONE=0x$(awk '$1=="done"{print substr($3,2)}' "$variant.map")
  export TRACE="$(realpath -m "$variant.tsv")"
  H=$(mktemp -d)
  HOME="$H" SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy timeout 60 "$DEVENV/bin/openmsx" -machine C-BIOS_MSX2 -cart "$variant.rom" -romtype Normal -script "$(pwd)/probe.tcl" >"$variant.log" 2>&1 || { cat "$variant.log"; rm -rf "$H"; exit 1; }
  rm -rf "$H"
done
for variant in fast_base v3; do
  export BEFORE=0x$(awk '$1=="before_op"{print substr($3,2)}' "$variant.map")
  export AFTER=0x$(awk '$1=="after_op"{print substr($3,2)}' "$variant.map")
  export DONE=0x$(awk '$1=="done"{print substr($3,2)}' "$variant.map")
  export TRACE="$(realpath -m "$variant-control.tsv")"
  H=$(mktemp -d)
  NO_WATCH=1 HOME="$H" SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy timeout 60 "$DEVENV/bin/openmsx" -machine C-BIOS_MSX2 -cart "$variant.rom" -romtype Normal -script "$(pwd)/probe.tcl" >"$variant-control.log" 2>&1 || { cat "$variant-control.log"; rm -rf "$H"; exit 1; }
  rm -rf "$H"
done
python3 validate.py
