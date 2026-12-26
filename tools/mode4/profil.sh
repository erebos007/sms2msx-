#!/bin/bash
# Releve le temps du Z80 dans un jeu porte, sous openMSX sans fenetre. Les nombres : profil.py.
#
#   PROFIL_DE=600 PROFIL_A=1000 PROFIL_BANQUE=0xEFA9 profil.sh JEU.tcl ROM MACHINE SORTIE
#
# JEU.tcl : lance la partie, joue, et tient a jour ::tk, le numero du pas (games/PenguinLand/moteur/tools/banc.tcl, avec
# ses variables). ROMTYPE : KonamiSCC par defaut. Comparer deux versions sur le meme parcours et les memes pas.
set -eu
T=$(realpath "$(dirname "$0")"); export PROFIL_SORTIE=$4 PROFIL_DE PROFIL_A PROFIL_BANQUE SDL_AUDIODRIVER=dummy
rm -f "$4"
timeout -k 3 "${DELAI:-110}" xvfb-run -a openmsx -machine "$3" -cart "$2" -romtype "${ROMTYPE:-KonamiSCC}" \
    -script "$1" -script "$T/profil.tcl" 2>&1 </dev/null | grep -v 'ALSA\|sequencer' || true
[ -s "$4" ] || { echo "pas de releve : la partie n'est pas allee au pas $PROFIL_A" >&2; exit 1; }
