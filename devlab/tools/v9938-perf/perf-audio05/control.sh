#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
DEVENV="${DEVENV:-$(realpath ../DevEnv-v1.1)}"
export CONTROL=1
name=guarded_scroll
for pair in FRAME:frame_marker LINE:line_marker CMD:cmd_marker DONE:done START:start_marker; do
 key=${pair%:*}; sym=${pair#*:}
 export "$key=0x$(awk -v sym="$sym" '$1==sym{print substr($3,2)}' "$name.map")"
done
export TRACE="$(realpath -m "$name-control.tsv")"
H=$(mktemp -d)
HOME="$H" SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy timeout 60 "$DEVENV/bin/openmsx" -machine C-BIOS_MSX2_EU -cart "$name.rom" -romtype Normal -script "$(pwd)/probe.tcl" >"$name-control.log" 2>&1 || { cat "$name-control.log"; rm -rf "$H"; exit 1; }
rm -rf "$H"
python3 - <<'PY'
from pathlib import Path
a=Path('guarded_scroll.tsv').read_text().splitlines();b=Path('guarded_scroll-control.tsv').read_text().splitlines()
assert a==b[:-1]
n=sum(r.startswith('line\t') for r in a)
assert b[-1]==f'ports\t{n}\t{n}',b[-1]
print('CONTROL PASS identical events; PSG register/data writes',n,n)
PY
