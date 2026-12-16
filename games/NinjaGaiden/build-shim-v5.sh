#!/bin/sh
# Ninja Gaiden SMS -> MSX2 : construit la ROM v5 (ASCII8) et la compare a la ROM de reference v5.
# NG_SRC : sources SMS privees (banque00.asm ...). NG_Z80ASM : z88dk-z80asm.
set -eu
cd "$(dirname "$0")"
SRC=${NG_SRC:?NG_SRC doit pointer vers les sources SMS}
Z=${NG_Z80ASM:-z88dk-z80asm}
export NG_Z80ASM=$Z
EXPECT=6bff9d7954922d9b09a8bf8c3541ea02f50b2338f9a1da3c893438df85a35bda
rm -rf build-v5; mkdir -p build-v5/bin build-v5/msx
python3 tools/patch_sources.py "$SRC" build-v5/src
cp msx/v5/vars.inc msx/v5/stage2.asm msx/v5/engine.asm msx/v5/boot.asm build-v5/msx/
( cd build-v5/msx && $Z -b -m stage2.asm >/dev/null && $Z -b engine.asm >/dev/null )
for s in msx_wfc msx_sat_upload msx_outi32 msx_names20 msx_vclear; do
  a=$(awk -v s=$s '$1==s{print $3}' build-v5/msx/stage2.map | head -n 1 | tr -d '$')
  test -n "$a"
  printf '%-20s equ $%s  ; MSX2 : etage 2\n' $s $a >> build-v5/src/materiel.inc
done
( cd build-v5/src && $Z -b fixe.asm >/dev/null && mv fixe.bin ../bin/fixe.bin )
for b in 02 03 04 05 06 07 08 09 10 11 12 13 14 15; do
  ( cd build-v5/src && $Z -b banque$b.asm >/dev/null && mv banque$b.bin ../bin/banque$b.bin )
done
( cd build-v5/msx && $Z -b boot.asm >/dev/null && mv boot.bin ../bin/boot.bin )
python3 tools/pack_rom.py build-v5/bin build-v5/ng_msx2.rom
python3 tools/preconv.py rom build-v5/bin build-v5/ng_msx2.rom
python3 tools/inject_bank.py build-v5/ng_msx2.rom 51 build-v5/msx/engine.bin
GOT=$(sha256sum build-v5/ng_msx2.rom | cut -d' ' -f1)
echo "SHA-256 : $GOT"
[ "$GOT" = "$EXPECT" ] && echo "OK : identique a la v5" || { echo "ECART par rapport a la v5"; exit 1; }
