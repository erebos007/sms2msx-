#!/bin/sh
# Ninja Gaiden, foret (1-1), jouable sur MSX2+ avec l'affichage de src/backend/msx2plus. Voir docs/FORET_NATIVE.md.
# NG_SRC : sources SMS privees. NG_ROM : ROM SMS. NG_DATA : un dossier par partie (02, 03, 11...), rempli par convert.py --carte : ps.bin, sources.bin, index.txt, avec son cat.bin ; et commun, par commun.py poses.
# NG_OUT : dossier de sortie, recree. NG_DEFS : options de z88dk-z80asm.
set -eu
cd "$(dirname "$0")"
Z=${NG_Z80ASM:-z88dk-z80asm}; export NG_Z80ASM=$Z
O=${NG_OUT:-$PWD/build-foret}; M=../../src/backend/msx2plus
rm -rf "$O"; mkdir -p "$O/a"
python3 tools/patch_sources.py "$NG_SRC" "$O/src"
python3 tools/foret.py adapter "$O/src"
for f in son son_maj boucles boucles_0 boucles_1; do sed 's/\r$//' msx/$f.asm > "$O/src/$f.asm"; done
for f in msx/foret/* $M/*.inc; do sed 's/\r$//' "$f" > "$O/a/$(basename "$f")"; done
python3 tools/foret.py tables "$NG_ROM" "$NG_DATA" "$O/a"
cp "$NG_DATA/commun/scenes.inc" "$O/a/"
cp -r "$NG_SRC" "$O/orig"
( cd "$O/orig" && $Z -b -m fixe.asm >/dev/null )
for s in Init GameMode_Loop VRAM_Copy; do printf 'defc %s = $%s\n' $s "$(awk -v s=$s '$1==s{print $3}' "$O/orig/fixe.map" | head -n 1 | tr -d '$')"; done > "$O/a/jeu.inc"
echo 'defc ram_GameMode = $DFF2' >> "$O/a/jeu.inc"
( cd "$O/a" && $Z -b -m -DRETARD_LIGNE=${NG_RETARD:-6} ${NG_DEFS:-} foret.asm )
python3 tools/foret.py lier "$O/a/foret.map" "$O/src"
( cd "$O/src" && $Z -b -m fixe.asm >/dev/null && mv fixe.bin fixe.map ../a/ )
awk '$1 ~ /^bo_(ennemis9|ennemis10|armes_objet|nom)$/{printf "%s equ %s\n", $1, $3}' "$O/a/fixe.map" >> "$O/src/materiel.inc"
for b in 02 03 04 05 06 07 08 09 10 11 12 13 14 15; do ( cd "$O/src" && $Z -b banque$b.asm >/dev/null && mv banque$b.bin ../a/ ); done
python3 tools/foret.py ranger "$O/a" "$NG_ROM" "$O/foret.rom"
