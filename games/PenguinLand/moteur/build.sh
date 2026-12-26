#!/bin/sh
# Penguin Land pour MSX2 et MSX2+, avec l'affichage de src/backend/msx2plus. Voir LISEZMOI.md.
# PL_DEFS=-DCPU_RAPIDE : variante 5,37 MHz pour les MSX2+ Panasonic ; sans, la ROM ne touche jamais a ce mode.
# PL_SRC : sources SMS privees. PL_DATA : dossier rempli par penguin.py convertir. PL_OUT : dossier de sortie, recree.
set -eu
cd "$(dirname "$0")"
Z=${PL_Z80ASM:-z88dk-z80asm}
O=${PL_OUT:-$PWD/build}; M=../../../src/backend/msx2plus
rm -rf "$O"; mkdir -p "$O/a"
cp -r "$PL_SRC" "$O/src"; cp -r "$PL_SRC" "$O/orig"
( cd "$O/orig" && $Z -b -m fixe.asm >/dev/null )
python3 tools/penguin.py adapter "$O/src"
for f in msx/* $M/*.inc; do sed 's/\r$//' "$f" > "$O/a/$(basename "$f")"; done
python3 tools/penguin.py tables "$PL_DATA" "$O/a"
cp "$PL_DATA/scenes.inc" "$PL_DATA/decor.bin" "$PL_DATA/immo.bin" "$PL_DATA/images.bin" "$O/a/"
for s in Init Object_AddSprites Sound_Update WaitFrame DisplayOff; do printf 'defc %s = $%s\n' $s "$(awk -v s=$s '$1==s{print $3}' "$O/orig/fixe.map" | head -n 1 | tr -d '$')"; done > "$O/a/jeu.inc"
printf 'defc corps_irq = $01F0           ; IRQ_Handler, apres la sauvegarde des registres\ndefc DESSIN_PINGOUIN = $1454\ndefc DESSIN_OEUF = $1845\n' >> "$O/a/jeu.inc"
( cd "$O/a" && $Z -b -m ${PL_DEFS:-} penguin.asm )
python3 tools/penguin.py lier "$O/a/penguin.map" "$O/src"
for b in fixe banque02 banque03 banque04 banque05 banque06 banque07; do ( cd "$O/src" && $Z -b -m $b.asm >/dev/null && mv $b.bin $b.map ../a/ ); done
awk 'NR==FNR{if($3 ~ /^\$/)a[$1]=$3; next} ($1 in a) && a[$1]!=$3 && $1!="MAPPER_SLOT2"{print "adresse du jeu deplacee :", $1, a[$1], $3; n++} END{exit n>0}' "$O/orig/fixe.map" "$O/a/fixe.map"
python3 tools/penguin.py ranger "$O/a" "$O/penguin.rom"
