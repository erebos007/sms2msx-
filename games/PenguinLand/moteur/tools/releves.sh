#!/bin/bash
# Ce que penguin.py convertir demande : une manche, les ecrans fixes, et tout ce que montrent les 50 manches.
#   releves.sh JEU.sms DOSSIER_DU_COEUR_Z80 SORTIE        environ 30 s sur 12 coeurs. Sorties privees : donnees du jeu.
set -eu
ROM=$(realpath "$1"); COEUR=$(realpath "$2"); T=$(realpath "$(dirname "$0")"); mkdir -p "$3"; cd "$3"; rm -rf tmp; mkdir tmp; cd tmp
gcc -O2 -w -I "$COEUR" "$T/ref_sms.c" -o ref_sms
python3 "$T/touches.py" carte.pad 1 1900 carte
for g in 1 2 3; do python3 "$T/touches.py" h$g.pad $g 9000; done
PAS_VRAM=100 ./ref_sms "$ROM" h1.pad ../niveau 2400
for m in 1 2 4 5 7 9 13 20 31 50; do echo $m; done | xargs -P 10 -I{} sh -c "PAS_VRAM=3 ./ref_sms '$ROM' h1.pad ../ecran_{} 440 {}"
PAS_VRAM=20 ./ref_sms "$ROM" h2.pad ../ecran_long 9000
POKE="700:C122:1" PAS_VRAM=3 ./ref_sms "$ROM" h1.pad ../ecran_fin 2310 50     # manche 50 declaree gagnee : la fin du jeu
export SANS_TRACE=1
for m in $(seq 1 50); do echo carte $m 1900; for g in 1 2 3; do echo h$g $m 9000; done; done |
    xargs -P 12 -L 1 bash -c "./ref_sms '$ROM' \$0.pad \$0_\$1 \$2 \$1 2>/dev/null"
cat *.cas > ../tout.cas; cat *.obj > ../tout.obj
cd ..; rm -r tmp
