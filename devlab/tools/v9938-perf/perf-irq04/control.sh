#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
DEVENV="${DEVENV:-$(realpath ../DevEnv-v1.1)}"
export CONTROL=1
for hz in 60 50; do
 machine=C-BIOS_MSX2
 [[ $hz != 50 ]] || machine=C-BIOS_MSX2_EU
 name="native_vblank-$hz-1000"
 for pair in IRQ:irq_marker VBLANK:vblank_marker AUDIO:audio_marker LOGIC:logic_marker SUBMIT:submit_marker COMMIT:commit_marker DONE:done; do
   key=${pair%:*}; sym=${pair#*:}
   export "$key=0x$(awk -v sym="$sym" '$1==sym{print substr($3,2)}' "$name.map")"
 done
 export TRACE="$(realpath -m "$name-control.tsv")"
 H=$(mktemp -d)
 HOME="$H" SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy timeout 60 "$DEVENV/bin/openmsx" -machine "$machine" -cart "$name.rom" -romtype Normal -script "$(pwd)/probe.tcl" >"$name-control.log" 2>&1 || { cat "$name-control.log"; rm -rf "$H"; exit 1; }
 rm -rf "$H"
done
python3 - <<'PY'
from pathlib import Path
for hz in (60,50):
    name=f'native_vblank-{hz}-1000'
    a=Path(name+'.tsv').read_text().splitlines();b=Path(name+'-control.tsv').read_text().splitlines()
    assert len(a)==len(b) and a[:-1]==b[:-1],name
    u=a[-1].split('\t');v=b[-1].split('\t')
    assert u[:18]==v[:18] and v[0]=='done'
    assert int(v[20])==int(v[21])==int(v[4]),(name,v[20:22],v[4])
    print(name,'CONTROL PASS identical events; PSG register/data writes',v[20],v[21])
PY
