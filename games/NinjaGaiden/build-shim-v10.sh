#!/bin/sh
# Ninja Gaiden SMS -> MSX2 : construit la ROM v10 (v9 + reconstruction rapide de la table de recoloration) et affiche son SHA-256.
# NG_SRC : sources SMS privees (banque00.asm ...). NG_Z80ASM : z88dk-z80asm. NG_KEEP_INTRO=1 : conserve l'intro.
# La ROM directe doit valoir EXPECT ; la variante avec intro a un autre SHA-256 (l'ecart est alors signale sans erreur).
set -eu
cd "$(dirname "$0")"
SRC=${NG_SRC:?NG_SRC doit pointer vers les sources SMS}
Z=${NG_Z80ASM:-z88dk-z80asm}
export NG_Z80ASM=$Z
EXPECT=425b4daf3140892e07ed250efc7ba6076ef12c4fb74af5c700449347d6049ed9
rm -rf build-v10; mkdir -p build-v10/bin build-v10/msx
python3 tools/patch_sources.py "$SRC" build-v10/src
cp msx/v5/vars.inc msx/v5/engine.asm msx/v5/boot.asm msx/v5/stage2.asm build-v10/msx/
( cd build-v10/msx && $Z -b -m stage2.asm >/dev/null && $Z -b engine.asm >/dev/null )
for s in msx_wfc msx_sat_upload msx_outi32 msx_names20 msx_vclear; do
  a=$(awk -v s=$s '$1==s{print $3}' build-v10/msx/stage2.map | head -n 1 | tr -d '$')
  test -n "$a"
  printf '%-20s equ $%s  ; MSX2 : etage 2\n' $s $a >> build-v10/src/materiel.inc
done
( cd build-v10/src && $Z -b fixe.asm >/dev/null && mv fixe.bin ../bin/fixe.bin )
for b in 02 03 04 05 06 07 08 09 10 11 12 13 14 15; do
  ( cd build-v10/src && $Z -b banque$b.asm >/dev/null && mv banque$b.bin ../bin/banque$b.bin )
done
( cd build-v10/msx && $Z -b boot.asm >/dev/null && mv boot.bin ../bin/boot.bin )
python3 tools/pack_rom.py build-v10/bin build-v10/ng_msx2.rom
python3 tools/preconv.py rom build-v10/bin build-v10/ng_msx2.rom
python3 tools/inject_bank.py build-v10/ng_msx2.rom 51 build-v10/msx/engine.bin
python3 tools/apply_ryu_stage_table.py build-v10/ng_msx2.rom "$Z"
python3 tools/apply_nt_blit.py build-v10/ng_msx2.rom "$Z"
python3 tools/apply_v9.py build-v10/ng_msx2.rom "$Z"
python3 tools/apply_v10.py build-v10/ng_msx2.rom "$Z"
GOT=$(sha256sum build-v10/ng_msx2.rom | cut -d' ' -f1)
echo "SHA-256 : $GOT"
if [ "$GOT" = "$EXPECT" ]; then echo "OK : identique a la v10 attendue"; else echo "ECART par rapport a la v10 directe (normal pour la variante avec intro)"; fi
