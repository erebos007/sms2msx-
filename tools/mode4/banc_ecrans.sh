#!/bin/bash
# Chronometre les ecrans fixes (mode4_ecran.inc) d'une ROM, et note une somme de chaque image montree. Deux passages, avant et
# apres un changement, se comparent avec compare_ecrans.py. Aucune image du jeu n'est enregistree.
#
#   banc_ecrans.sh REGLAGES ROM MAP SORTIE MACHINE [CAS ...]
#   compare_ecrans.py SORTIE_AVANT SORTIE_APRES
#
# Ex. : banc_ecrans.sh games/NinjaGaiden/tools/ecrans.conf jeu.rom foret.map sortie/v18 C-BIOS_MSX2_EU 6_0:500 2_0:1500
# CAS : NOM:PAS. NOM est donne au pilote du jeu, PAS = pas de jeu a jouer. Sans CAS : ECR_CAS des reglages.
# TACHES : openMSX lances ensemble (6). DELAI : secondes par cas (100). OPENMSX_OPT : options d'openMSX.
#
# REGLAGES, un fichier par jeu (exemple : games/PenguinLand/moteur/tools/ecrans.conf) :
#   ECR_BANQUE  banque de 16 Ko de la ROM ou est assemble mode4_ecran.inc, vue en $4000
#   ECR_PILOTE  fichier Tcl du jeu, a cote des reglages : choisit l'ecran, appuie sur les touches, fige le hasard. Il dispose de
#               $NOM, de « octet ADRESSE », « mot ADRESSE », et de « repere », a appeler quand l'ecran est demande
#   ECR_CAS     cas par defaut
# MAP doit contenir SCENE (1 = ecran fixe) et PAS (pas de jeu termines, 2 octets), en plus des etiquettes du module.
set -eu
T=$(realpath "$(dirname "$0")"); D=$(realpath "$(dirname "$1")"); . "$1"
export R=$(realpath "$2") C=$(realpath "$3") S=$4 M=$5 T PILOTE="$D/$ECR_PILOTE" SDL_AUDIODRIVER=dummy DELAI=${DELAI:-100}; shift 5
[ $# -gt 0 ] || set -- $ECR_CAS
mkdir -p "$S"; S=$(realpath "$S")
for s in m4ec_allume m4ec_dessine m4ec_montre m4ec_coupe m4ec_haut m4ec_bas mi_pal SCENE PAS; do
    v=$(awk -v s=$s '$1==s{print substr($3,2); exit}' "$C"); [ -n "$v" ] || { echo "$s absent de $C"; exit 1; }; export A_$s=0x$v; done
o() { od -An -tu1 -j $((ECR_BANQUE * 16384 + $1 - 16384)) -N 1 "$R" | tr -d ' '; }
export O_allume=$(o $A_m4ec_allume) O_dessine=$(o $A_m4ec_dessine) O_montre=$(o $A_m4ec_montre) O_pal=$(o $A_mi_pal)
un() { export NOM=${1%:*} NT=${1#*:} OUT="$S/${1%:*}.txt"; rm -f "$OUT"
    timeout -k 3 $DELAI xvfb-run -a openmsx -machine $M -cart "$R" -romtype ${ROMTYPE:-KonamiSCC} ${OPENMSX_OPT:-} -script "$T/banc_ecrans.tcl" 2>&1 | grep -v 'ALSA\|sequencer' | head -3 || true
    grep -q '^FIN' "$OUT" 2>/dev/null || echo "$NOM : pas termine en $DELAI s"; }
export -f un; printf '%s\n' "$@" | xargs -P ${TACHES:-6} -I{} bash -c 'un "$1"' _ {}
