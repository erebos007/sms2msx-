#!/bin/sh
# Ninja Gaiden SMS -> MSX2 : construit la ROM de test v19 = v18 + interface VDP du moteur (R#15 fixe a 2 pendant une session). Affiche son SHA-256.
# Le run du 22/12 (15 h) mesure cette ROM avec la sonde enrichie (etat1_cellules_top, etat1_sources_top, etat5_sources_top, etat1_retours_par_cellule) : la ROM ne change pas.
# NG_SRC : sources SMS privees (banque00.asm ...). NG_Z80ASM : z88dk-z80asm. Demarrage direct requis (pas de NG_KEEP_INTRO).
set -eu
cd "$(dirname "$0")"
SRC=${NG_SRC:?NG_SRC doit pointer vers les sources SMS}
Z=${NG_Z80ASM:-z88dk-z80asm}
export NG_Z80ASM=$Z
rm -rf build-v19; mkdir -p build-v19/bin build-v19/msx
python3 tools/patch_sources.py "$SRC" build-v19/src
python3 tools/patch_engine_v17.py msx/v5 build-v19/msx
cp msx/v5/vars.inc msx/v5/boot.asm build-v19/msx/
cp msx/v5/engine.asm build-v19/msx/engine_orig.asm
( cd build-v19/msx && $Z -b -m stage2.asm >/dev/null && $Z -b -m engine.asm >/dev/null && $Z -b -m engine_orig.asm >/dev/null )
for s in msx_wfc msx_sat_upload msx_outi32 msx_names20 msx_vclear; do
  a=$(awk -v s=$s '$1==s{print $3}' build-v19/msx/stage2.map | head -n 1 | tr -d '$')
  test -n "$a"
  printf '%-20s equ $%s  ; MSX2 : etage 2\n' $s $a >> build-v19/src/materiel.inc
done
( cd build-v19/src && $Z -b fixe.asm >/dev/null && mv fixe.bin ../bin/fixe.bin )
for b in 02 03 04 05 06 07 08 09 10 11 12 13 14 15; do
  ( cd build-v19/src && $Z -b banque$b.asm >/dev/null && mv banque$b.bin ../bin/banque$b.bin )
done
( cd build-v19/msx && $Z -b boot.asm >/dev/null && mv boot.bin ../bin/boot.bin )
python3 tools/pack_rom.py build-v19/bin build-v19/ng_msx2.rom
python3 tools/preconv.py rom build-v19/bin build-v19/ng_msx2.rom
python3 tools/inject_bank.py build-v19/ng_msx2.rom 51 build-v19/msx/engine.bin
python3 tools/apply_ryu_stage_table.py build-v19/ng_msx2.rom "$Z"
python3 tools/apply_nt_blit.py build-v19/ng_msx2.rom "$Z"
python3 tools/apply_v9.py build-v19/ng_msx2.rom "$Z"
python3 tools/apply_v10.py build-v19/ng_msx2.rom "$Z"
python3 tools/apply_v12.py build-v19/ng_msx2.rom "$Z"
python3 tools/apply_v14.py build-v19/ng_msx2.rom "$Z" build-v19/msx/stage2.map
python3 tools/anim_extract.py build-v19/bin build-v19/anim_overlay.bin build-v19/anim_tab.inc
python3 tools/apply_v15.py build-v19/ng_msx2.rom "$Z" build-v19/msx/stage2.map build-v19/anim_overlay.bin build-v19/anim_tab.inc
python3 tools/apply_v18.py build-v19/ng_msx2.rom "$Z" build-v19/msx/engine.map build-v19/msx/engine_orig.map
python3 tools/apply_v19.py build-v19/ng_msx2.rom "$Z" build-v19/msx/engine.map
echo "SHA-256 : $(sha256sum build-v19/ng_msx2.rom | cut -d' ' -f1)"
