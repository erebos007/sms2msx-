#!/usr/bin/env python3
"""Applique a une ROM MSX2 ASCII8 de la serie v5 la table de couleurs fixes de Ryu pour les 8 stages.
Usage : apply_ryu_stage_table.py <rom> [z88dk-z80asm]
- assemble msx/v7/ryu_apply.asm (org $A760) et l'ecrit en banque 51, dans la zone libre apres le moteur ;
- remplace le saut final de pal_changed dans l'etage 2 (copie de la ROM a $4040, execute en $E000) par un saut vers la routine.
pal_changed n'est appelee que par le moteur, banque 51 en fenetre $A000 et interruptions inhibees."""
import shutil, subprocess, sys, tempfile
from pathlib import Path

def main(rom_path, z80asm='z88dk-z80asm'):
    rom = bytearray(Path(rom_path).read_bytes())
    asm = Path(__file__).resolve().parent.parent / 'msx' / 'v7' / 'ryu_apply.asm'
    with tempfile.TemporaryDirectory() as t:
        shutil.copy(asm, t)
        r = subprocess.run([z80asm, '-b', 'ryu_apply.asm'], cwd=t, capture_output=True, text=True)
        out = Path(t) / 'ryu_apply.bin'
        if not out.exists(): sys.exit(r.stdout + r.stderr)
        code = out.read_bytes()
    off = 51 * 0x2000 + 0x760
    if len(code) > 0x2000 - 0x760: sys.exit('routine trop grande pour la banque 51')
    if set(rom[off:off + len(code)]) != {0xFF}: sys.exit('zone de la banque 51 non libre')
    blob = bytes(rom[0x40:0x40 + 0xC00])
    k = blob.find(bytes.fromhex('DD2131F0FD2151F0'))
    j = blob.find(bytes.fromhex('C3AEE2'), k) if k > 0 else -1
    if not 0 < j - k < 0x80: sys.exit('fin de pal_changed introuvable dans l etage 2')
    rom[off:off + len(code)] = code
    rom[0x40 + j + 1:0x40 + j + 3] = bytes.fromhex('60A7')
    Path(rom_path).write_bytes(bytes(rom))
    print('couleurs de Ryu par stage : routine de', len(code), 'octets en banque 51 ($A760), saut patche a $%04X' % (0xE000 + j))

if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else 'z88dk-z80asm')
