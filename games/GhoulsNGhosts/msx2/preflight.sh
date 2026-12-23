#!/usr/bin/env bash
# Run from the repository root with the DevLab environment loaded.
set -euo pipefail
unset GNG_CAPTURE PYTHONOPTIMIZE
d=games/GhoulsNGhosts/msx2
rom=${1:?v1.2 ROM}
emu=${2:?local SMS Plus GX checkout}
zones=${3:?reconstructed zones folder}
make framework-check
python3 "$d/build.py" "$rom"
python3 "$d/audio_check.py" "$rom" build/gng/gng-ascii8-s5.rom
bash "$d/reference.sh" "$emu" "$rom"
python3 "$d/actors.py"
python3 "$d/actors.py" --actions
python3 "$d/actors.py" --route
python3 "$d/actors.py" --ladder
python3 "$d/spells.py"
python3 "$d/facing.py"
python3 "$d/cadence.py" build/gng/ref-130.log
python3 "$d/lifecycle.py"
python3 "$d/video_features.py" "$rom"
python3 "$d/visual_replay.py"
python3 "$d/chest_check.py"
python3 "$d/transition.py"
python3 "$d/shops.py"
python3 "$d/bosses.py"
python3 "$d/ending.py"
python3 "$d/verify.py" -s5
python3 "$d/zones.py" "$zones" ASCII8 -s5
sha256sum build/gng/gng-ascii8-s5.rom
