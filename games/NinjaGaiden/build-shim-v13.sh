#!/bin/sh
# Ninja Gaiden SMS -> MSX2 : construit la ROM de test v13 = v12 (v10 + menu de stages) + dedoublonnage de la liste de rectangles de restauration. Affiche son SHA-256.
# NG_SRC : sources SMS privees (banque00.asm ...). NG_Z80ASM : z88dk-z80asm. Demarrage direct requis (pas de NG_KEEP_INTRO).
set -eu
cd "$(dirname "$0")"
SRC=${NG_SRC:?NG_SRC doit pointer vers les sources SMS}
Z=${NG_Z80ASM:-z88dk-z80asm}
export NG_Z80ASM=$Z
rm -rf build-v13; mkdir -p build-v13/bin build-v13/msx
python3 tools/patch_sources.py "$SRC" build-v13/src
cp msx/v5/vars.inc msx/v5/engine.asm msx/v5/boot.asm msx/v5/stage2.asm build-v13/msx/
( cd build-v13/msx && $Z -b -m stage2.asm >/dev/null && $Z -b engine.asm >/dev/null )
for s in msx_wfc msx_sat_upload msx_outi32 msx_names20 msx_vclear; do
  a=$(awk -v s=$s '$1==s{print $3}' build-v13/msx/stage2.map | head -n 1 | tr -d '$')
  test -n "$a"
  printf '%-20s equ $%s  ; MSX2 : etage 2\n' $s $a >> build-v13/src/materiel.inc
done
( cd build-v13/src && $Z -b fixe.asm >/dev/null && mv fixe.bin ../bin/fixe.bin )
for b in 02 03 04 05 06 07 08 09 10 11 12 13 14 15; do
  ( cd build-v13/src && $Z -b banque$b.asm >/dev/null && mv banque$b.bin ../bin/banque$b.bin )
done
( cd build-v13/msx && $Z -b boot.asm >/dev/null && mv boot.bin ../bin/boot.bin )
python3 tools/pack_rom.py build-v13/bin build-v13/ng_msx2.rom
python3 tools/preconv.py rom build-v13/bin build-v13/ng_msx2.rom
python3 tools/inject_bank.py build-v13/ng_msx2.rom 51 build-v13/msx/engine.bin
python3 tools/apply_ryu_stage_table.py build-v13/ng_msx2.rom "$Z"
python3 tools/apply_nt_blit.py build-v13/ng_msx2.rom "$Z"
python3 tools/apply_v9.py build-v13/ng_msx2.rom "$Z"
python3 tools/apply_v10.py build-v13/ng_msx2.rom "$Z"
python3 tools/apply_v12.py build-v13/ng_msx2.rom "$Z"
python3 tools/apply_v13.py build-v13/ng_msx2.rom "$Z"
echo "SHA-256 : $(sha256sum build-v13/ng_msx2.rom | cut -d' ' -f1)"
