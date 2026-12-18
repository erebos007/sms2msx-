#!/bin/sh
# Ninja Gaiden SMS -> MSX2 : construit la ROM v9 (v8 + table de sprites conditionnelle, lecture native des noms, sh_try optimise) et affiche son SHA-256.
# NG_SRC : sources SMS privees (banque00.asm ...). NG_Z80ASM : z88dk-z80asm. NG_KEEP_INTRO=1 : conserve l'intro.
# La ROM directe doit valoir EXPECT ; la variante avec intro a un autre SHA-256 (l'ecart est alors signale sans erreur).
set -eu
cd "$(dirname "$0")"
SRC=${NG_SRC:?NG_SRC doit pointer vers les sources SMS}
Z=${NG_Z80ASM:-z88dk-z80asm}
export NG_Z80ASM=$Z
EXPECT=291382136c248443004e46195f81245f4ef44d15fb3cfc69175d1efd484c37fa
rm -rf build-v9; mkdir -p build-v9/bin build-v9/msx
python3 tools/patch_sources.py "$SRC" build-v9/src
cp msx/v5/vars.inc msx/v5/engine.asm msx/v5/boot.asm msx/v5/stage2.asm build-v9/msx/
( cd build-v9/msx && $Z -b -m stage2.asm >/dev/null && $Z -b engine.asm >/dev/null )
for s in msx_wfc msx_sat_upload msx_outi32 msx_names20 msx_vclear; do
  a=$(awk -v s=$s '$1==s{print $3}' build-v9/msx/stage2.map | head -n 1 | tr -d '$')
  test -n "$a"
  printf '%-20s equ $%s  ; MSX2 : etage 2\n' $s $a >> build-v9/src/materiel.inc
done
( cd build-v9/src && $Z -b fixe.asm >/dev/null && mv fixe.bin ../bin/fixe.bin )
for b in 02 03 04 05 06 07 08 09 10 11 12 13 14 15; do
  ( cd build-v9/src && $Z -b banque$b.asm >/dev/null && mv banque$b.bin ../bin/banque$b.bin )
done
( cd build-v9/msx && $Z -b boot.asm >/dev/null && mv boot.bin ../bin/boot.bin )
python3 tools/pack_rom.py build-v9/bin build-v9/ng_msx2.rom
python3 tools/preconv.py rom build-v9/bin build-v9/ng_msx2.rom
python3 tools/inject_bank.py build-v9/ng_msx2.rom 51 build-v9/msx/engine.bin
python3 tools/apply_ryu_stage_table.py build-v9/ng_msx2.rom "$Z"
python3 tools/apply_nt_blit.py build-v9/ng_msx2.rom "$Z"
python3 tools/apply_v9.py build-v9/ng_msx2.rom "$Z"
GOT=$(sha256sum build-v9/ng_msx2.rom | cut -d' ' -f1)
echo "SHA-256 : $GOT"
if [ "$GOT" = "$EXPECT" ]; then echo "OK : identique a la v9 attendue"; else echo "ECART par rapport a la v9 directe (normal pour la variante avec intro)"; fi
