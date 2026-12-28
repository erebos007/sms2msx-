#!/bin/bash
# Compare le son d'un jeu porte a celui de la SMS, son par son, dans les registres des puces.
#
#   banc_son.sh REGLAGES JEU.sms ROM MAP SORTIE [MACHINE:PUCE ...]
#
# MAP : penguin.map ou equivalent (son_envoi, sn_fait, vb_fin, DUS, SN_OCT). PUCE : scc, ronde (SCC_RONDE), psg ou fm, celle attendue.
# Par defaut : C-BIOS_MSX2_EU:scc C-BIOS_MSX2+_EU:fm. OPENMSX_OPT : options d'openMSX. Z80CORE : dossier de z80.c.
#
# REGLAGES, un fichier par jeu (exemple : games/PenguinLand/moteur/tools/son.conf) :
#   SON_MAJ      adresse du pilote, appele a chaque image       SON_BANQUE  banque SMS en $4000 a ce moment
#   SON_DEMANDE  octet ou le jeu ecrit le son voulu             SON_POSE    « adresse=valeur » avant chaque demande (priorite)
#   SON_EFFACE   debut et fin de la RAM du pilote               SON_PRET    une ou deux adresses : jeu demarre
#   SON_GARDE    « adresse=valeur » : bonne banque en place     SON_MUSIQUES, SON_BRUITAGES, SON_ARRET : numeros
set -eu
T=$(realpath "$(dirname "$0")"); set -a; . "$1"; set +a
J=$(realpath "$2"); R=$(realpath "$3"); C=$(realpath "$4"); mkdir -p "$5"; cd "$5"; shift 5
[ $# -gt 0 ] || set -- C-BIOS_MSX2_EU:scc C-BIOS_MSX2+_EU:fm
gcc -O2 -w -I "$Z80CORE" "$T/ref_son.c" -o ref_son
python3 "$T/compare_son.py" programme prog.txt "$SON_MUSIQUES" "$SON_BRUITAGES" "${SON_ARRET:-}"
./ref_son "$J" prog.txt sms0 0; ./ref_son "$J" prog.txt sms1 1
for s in vb_fin DUS son_envoi sn_fait SN_OCT; do export A_$s=0x$(awk -v s=$s '$1==s{print substr($3,2); exit}' "$C"); done
export PROG=prog.txt SDL_AUDIODRIVER=dummy
for x; do OUT=msx_${x/:/_} timeout -k 3 110 xvfb-run -a openmsx -machine "${x%:*}" -cart "$R" -romtype ${ROMTYPE:-KonamiSCC} ${OPENMSX_OPT:-} -script "$T/banc_son.tcl" 2>&1 | grep -v 'ALSA\|sequencer' & done; wait
n=0; for x; do p=${x#*:}; echo "== ${x%:*}, $p"; python3 "$T/compare_son.py" compare sms$([ $p = fm ] && echo 1 || echo 0) msx_${x/:/_} $p || n=1; done; exit $n
