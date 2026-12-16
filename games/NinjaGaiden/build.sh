#!/bin/sh
# Ninja Gaiden SMS -> MSX2 : construit la ROM (ASCII8) et la compare a la ROM de reference v4c.
# NG_SRC : sources SMS privees (banque00.asm ...). NG_Z80ASM : z88dk-z80asm.
set -eu
cd "$(dirname "$0")"
SRC=${NG_SRC:?NG_SRC doit pointer vers les sources SMS}
Z=${NG_Z80ASM:-z88dk-z80asm}
export NG_Z80ASM=$Z
EXPECT=2baf51dd615928d5ba1647bc9f8483190a46794b00ed196ac442d65979ac9609
python3 tools/patch_sources.py "$SRC" build/src
NG_RAM_INC=build/src/ram.inc python3 tools/build_stage2.py msx build/stage2
cat build/stage2/symbols.inc >> build/src/materiel.inc
mkdir -p build/bin
( cd build/src && $Z -b fixe.asm >/dev/null && mv fixe.bin ../bin/fixe.bin )
for b in 02 03 04 05 06 07 08 09 10 11 12 13 14 15; do
  ( cd build/src && $Z -b banque$b.asm >/dev/null && mv banque$b.bin ../bin/banque$b.bin )
done
cp msx/boot.asm build/stage2/boot.asm
( cd build/stage2 && $Z -b boot.asm >/dev/null && mv boot.bin ../bin/boot.bin )
python3 tools/pack_rom.py build/bin build/ng_msx2.rom
python3 tools/preconv.py rom build/bin build/ng_msx2.rom
GOT=$(sha256sum build/ng_msx2.rom | cut -d' ' -f1)
echo "SHA-256 : $GOT"
[ "$GOT" = "$EXPECT" ] && echo "OK : identique a la v4c" || { echo "ECART par rapport a la v4c"; exit 1; }
