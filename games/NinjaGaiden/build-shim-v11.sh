#!/bin/sh
# Ninja Gaiden SMS -> MSX2 : construit la ROM v11 (v10 + prototype 1 de defilement materiel R#18) et affiche son SHA-256.
# NG_SRC : sources SMS privees (banque00.asm ...). NG_Z80ASM : z88dk-z80asm. NG_KEEP_INTRO=1 : conserve l'intro.
# La ROM directe doit valoir EXPECT ; la variante avec intro a un autre SHA-256 (l'ecart est alors signale sans erreur).
set -eu
cd "$(dirname "$0")"
SRC=${NG_SRC:?NG_SRC doit pointer vers les sources SMS}
Z=${NG_Z80ASM:-z88dk-z80asm}
export NG_Z80ASM=$Z
EXPECT=4194c107cd990441df0622295c2cbe71e0271faa0e830ab3a1c6cb822ec4a06d
rm -rf build-v11; mkdir -p build-v11/bin build-v11/msx
python3 tools/patch_sources.py "$SRC" build-v11/src
cp msx/v5/vars.inc msx/v5/engine.asm msx/v5/boot.asm msx/v5/stage2.asm build-v11/msx/
( cd build-v11/msx && $Z -b -m stage2.asm >/dev/null && $Z -b engine.asm >/dev/null )
for s in msx_wfc msx_sat_upload msx_outi32 msx_names20 msx_vclear; do
  a=$(awk -v s=$s '$1==s{print $3}' build-v11/msx/stage2.map | head -n 1 | tr -d '$')
  test -n "$a"
  printf '%-20s equ $%s  ; MSX2 : etage 2\n' $s $a >> build-v11/src/materiel.inc
done
( cd build-v11/src && $Z -b fixe.asm >/dev/null && mv fixe.bin ../bin/fixe.bin )
for b in 02 03 04 05 06 07 08 09 10 11 12 13 14 15; do
  ( cd build-v11/src && $Z -b banque$b.asm >/dev/null && mv banque$b.bin ../bin/banque$b.bin )
done
( cd build-v11/msx && $Z -b boot.asm >/dev/null && mv boot.bin ../bin/boot.bin )
python3 tools/pack_rom.py build-v11/bin build-v11/ng_msx2.rom
python3 tools/preconv.py rom build-v11/bin build-v11/ng_msx2.rom
python3 tools/inject_bank.py build-v11/ng_msx2.rom 51 build-v11/msx/engine.bin
python3 tools/apply_ryu_stage_table.py build-v11/ng_msx2.rom "$Z"
python3 tools/apply_nt_blit.py build-v11/ng_msx2.rom "$Z"
python3 tools/apply_v9.py build-v11/ng_msx2.rom "$Z"
python3 tools/apply_v10.py build-v11/ng_msx2.rom "$Z"
python3 tools/apply_v11.py build-v11/ng_msx2.rom "$Z"
GOT=$(sha256sum build-v11/ng_msx2.rom | cut -d' ' -f1)
echo "SHA-256 : $GOT"
if [ "$GOT" = "$EXPECT" ]; then echo "OK : identique a la v11 attendue"; else echo "ECART par rapport a la v11 directe (normal pour la variante avec intro)"; fi
