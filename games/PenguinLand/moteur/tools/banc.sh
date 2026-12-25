#!/bin/bash
# Rejoue TOUCHES sur la cartouche, puis compare a la trace de ref_sms.
#   banc.sh DOSSIER_BUILD MACHINE TOUCHES REFERENCE SORTIE PAS [MANCHE] ["IMAGES"]
# Ex. : banc.sh build C-BIOS_MSX2_EU h1.pad niveau sortie/msx2 1500 0 "100 700"
set -eu
T=$(realpath "$(dirname "$0")"); B=$(realpath "$1"); M=$2; export TOUCHES=$(realpath "$3") NT=$6 MANCHE=${7:-0} IMAGES="${8:-}" SDL_AUDIODRIVER=dummy
R=$4; mkdir -p "$(dirname "$5")"; export OUT=$(realpath "$5")
export VBF=0x$(awk '$1=="vb_fin"{print substr($3,2)}' "$B/a/penguin.map")
timeout ${DELAI:-100} xvfb-run -a openmsx -machine $M -cart "$B/penguin.rom" -romtype KonamiSCC -script "$T/banc.tcl" 2>&1 | grep -v 'ALSA\|sequencer' | head -5 || true
python3 "$T/comparer.py" "$R" "$OUT"
