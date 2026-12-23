#!/bin/sh
# Ninja Gaiden SMS -> MSX2 : base allegee de la migration hors du shim VDP (shim v5..v12, sans les optimisations v13 a v20).
# Le shim ne sert plus que de filet ; les routines natives (msx/native) viendront s'y ajouter.
# NG_SRC : sources SMS privees. NG_Z80ASM : z88dk-z80asm. NG_PYNUMPY : Python avec NumPy.
set -eu
cd "$(dirname "$0")"
SRC=${NG_SRC:?NG_SRC doit pointer vers les sources SMS}
Z=${NG_Z80ASM:-z88dk-z80asm}
export NG_Z80ASM=$Z
# preconv.py demande NumPy ; NG_PYNUMPY designe un autre interpreteur si besoin
NG_PYNUMPY=${NG_PYNUMPY:-python3}
rm -rf build-native; mkdir -p build-native/bin build-native/msx
python3 tools/patch_sources.py "$SRC" build-native/src
cp msx/v5/vars.inc msx/v5/engine.asm msx/v5/boot.asm msx/v5/stage2.asm build-native/msx/
( cd build-native/msx && $Z -b -m stage2.asm >/dev/null && $Z -b engine.asm >/dev/null )
for s in msx_wfc msx_sat_upload msx_outi32 msx_names20 msx_vclear; do
  a=$(awk -v s=$s '$1==s{print $3}' build-native/msx/stage2.map | head -n 1 | tr -d '$')
  test -n "$a"
  printf '%-20s equ $%s  ; MSX2 : etage 2\n' $s $a >> build-native/src/materiel.inc
done
( cd build-native/src && $Z -b fixe.asm >/dev/null && mv fixe.bin ../bin/fixe.bin )
for b in 02 03 04 05 06 07 08 09 10 11 12 13 14 15; do
  ( cd build-native/src && $Z -b banque$b.asm >/dev/null && mv banque$b.bin ../bin/banque$b.bin )
done
( cd build-native/msx && $Z -b boot.asm >/dev/null && mv boot.bin ../bin/boot.bin )
python3 tools/pack_rom.py build-native/bin build-native/ng_msx2.rom
$NG_PYNUMPY tools/preconv.py rom build-native/bin build-native/ng_msx2.rom
python3 tools/inject_bank.py build-native/ng_msx2.rom 51 build-native/msx/engine.bin
python3 tools/apply_ryu_stage_table.py build-native/ng_msx2.rom "$Z"
python3 tools/apply_nt_blit.py build-native/ng_msx2.rom "$Z"
python3 tools/apply_v9.py build-native/ng_msx2.rom "$Z"
python3 tools/apply_v10.py build-native/ng_msx2.rom "$Z"
python3 tools/apply_v12.py build-native/ng_msx2.rom "$Z"
echo "SHA-256 : $(sha256sum build-native/ng_msx2.rom | cut -d' ' -f1)"
