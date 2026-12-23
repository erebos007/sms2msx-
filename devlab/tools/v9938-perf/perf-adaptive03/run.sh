#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
DEVENV="${DEVENV:-$(realpath ../DevEnv-v1.1)}"
python3 generate.py
export VARIANTS="${VARIANTS:-direct cache adaptive h1 h2 h5 h7 jitter h2_lo hyst3 hyst7 hyst_jitter hinted broken hinted_broken}"
for variant in $VARIANTS; do
 flags=(-DFAST_ADDRESS -DCACHE_V2)
 case "$variant" in
  cache) flags+=(-DCACHE_ENABLED);;
  adaptive) flags+=(-DADAPTIVE);;
  h1) flags+=(-DADAPTIVE -DHOLD_BATCHES=1);;
  h2) flags+=(-DADAPTIVE -DHOLD_BATCHES=2);;
  h5) flags+=(-DADAPTIVE -DHOLD_BATCHES=5);;
  h7) flags+=(-DADAPTIVE -DHOLD_BATCHES=7);;
  jitter) flags+=(-DADAPTIVE -DHOLD_BATCHES=2 -DPROBE_JITTER);;
  h2_lo) flags+=(-DADAPTIVE -DHOLD_BATCHES=2 -DHIT_LIMIT=12);;
  hyst3) flags+=(-DADAPTIVE -DHYSTERESIS);;
  hyst7) flags+=(-DADAPTIVE -DHYSTERESIS -DHOLD_BATCHES=7);;
  hyst_jitter) flags+=(-DADAPTIVE -DHYSTERESIS -DHOLD_BATCHES=2 -DPROBE_JITTER);;
  hinted) flags+=(-DHINTED);;
  hinted_broken) flags+=(-DHINTED -DBROKEN_HINTED);;
  broken) flags+=(-DADAPTIVE -DBROKEN_REENTRY);;
 esac
 "$DEVENV/bin/z88dk-z80asm" -b -m "${flags[@]}" -o="$variant.rom" adaptive.asm
 ENDHEX=$(awk '$1=="fixture_end"{print substr($3,2)}' "$variant.map")
 (( 16#$ENDHEX <= 0x8000 )) || { echo "Fixture spills into unmapped page: $ENDHEX"; exit 1; }
 export BEFORE=0x$(awk '$1=="before_op"{print substr($3,2)}' "$variant.map")
 export AFTER=0x$(awk '$1=="after_op"{print substr($3,2)}' "$variant.map")
 export DONE=0x$(awk '$1=="done"{print substr($3,2)}' "$variant.map")
 for profile in 0 1; do
  [[ $profile == 0 || $variant == adaptive || $variant == hinted ]] || continue
  export TRACE="$(realpath -m "$variant-$profile.tsv")"
  H=$(mktemp -d)
  NO_WATCH=$profile HOME="$H" SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy timeout 60 "$DEVENV/bin/openmsx" -machine C-BIOS_MSX2 -cart "$variant.rom" -romtype Normal -script "$(pwd)/probe.tcl" >"$variant-$profile.log" 2>&1 || { cat "$variant-$profile.log"; rm -rf "$H"; exit 1; }
  rm -rf "$H"
 done
done
python3 validate.py
