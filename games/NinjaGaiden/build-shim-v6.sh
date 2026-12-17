#!/bin/sh
# Ninja Gaiden SMS -> MSX2 : construit la ROM v6 (v5 + couleurs fixes de Ryu) et verifie son SHA-256.
# NG_SRC : sources SMS privees (banque00.asm ...). NG_Z80ASM : z88dk-z80asm.
set -eu
cd "$(dirname "$0")"
SRC=${NG_SRC:?NG_SRC doit pointer vers les sources SMS}
Z=${NG_Z80ASM:-z88dk-z80asm}
export NG_Z80ASM=$Z
EXPECT=627c6305992a351653550ee5c8479e6f94619951892699e92219272eda0dc8d6
rm -rf build-v6; mkdir -p build-v6/bin build-v6/msx
python3 tools/patch_sources.py "$SRC" build-v6/src
cp msx/v5/vars.inc msx/v5/engine.asm msx/v5/boot.asm build-v6/msx/
python3 tools/mk_stage2_v6.py msx/v5/stage2.asm build-v6/msx/stage2.asm
( cd build-v6/msx && $Z -b -m stage2.asm >/dev/null && $Z -b engine.asm >/dev/null )
for s in msx_wfc msx_sat_upload msx_outi32 msx_names20 msx_vclear; do
  a=$(awk -v s=$s '$1==s{print $3}' build-v6/msx/stage2.map | head -n 1 | tr -d '$')
  test -n "$a"
  printf '%-20s equ $%s  ; MSX2 : etage 2\n' $s $a >> build-v6/src/materiel.inc
done
( cd build-v6/src && $Z -b fixe.asm >/dev/null && mv fixe.bin ../bin/fixe.bin )
for b in 02 03 04 05 06 07 08 09 10 11 12 13 14 15; do
  ( cd build-v6/src && $Z -b banque$b.asm >/dev/null && mv banque$b.bin ../bin/banque$b.bin )
done
( cd build-v6/msx && $Z -b boot.asm >/dev/null && mv boot.bin ../bin/boot.bin )
python3 tools/pack_rom.py build-v6/bin build-v6/ng_msx2.rom
python3 tools/preconv.py rom build-v6/bin build-v6/ng_msx2.rom
python3 tools/inject_bank.py build-v6/ng_msx2.rom 51 build-v6/msx/engine.bin
GOT=$(sha256sum build-v6/ng_msx2.rom | cut -d' ' -f1)
echo "SHA-256 : $GOT"
[ "$GOT" = "$EXPECT" ] && echo "OK : identique a la v6 attendue" || { echo "ECART par rapport a la v6"; exit 1; }
