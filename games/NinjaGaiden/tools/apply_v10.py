#!/usr/bin/env python3
"""v10 : recoloration $FC00 reconstruite plus vite (l2c_build, $E2BF), appliquee a une ROM v9.
Usage : apply_v10.py <rom> [z88dk-z80asm]
La reconstruction est appelee a chaque changement de palette emulee (pal_changed -> $E2AE) pendant l'instantane du moteur, interruptions coupees.
Mesure (parcours marche, emulateur local) : 716 -> 749 ticks sur 900 images.
"""
import shutil, subprocess, sys, tempfile
from pathlib import Path

OFF = 0x40 + 0x2BF
ORIG = bytes.fromhex('2150f01100ff011000edb00e00')

def main(rom_path, z80asm='z88dk-z80asm'):
    rom = bytearray(Path(rom_path).read_bytes())
    asm = Path(__file__).resolve().parent.parent / 'msx' / 'v10' / 'l2c_build.asm'
    with tempfile.TemporaryDirectory() as t:
        shutil.copy(asm, t)
        r = subprocess.run([z80asm, '-b', 'l2c_build.asm'], cwd=t, capture_output=True, text=True)
        out = Path(t) / 'l2c_build.bin'
        if not out.exists(): sys.exit(r.stdout + r.stderr)
        code = out.read_bytes()
    if len(code) > 47: sys.exit('l2c_build trop grand (ancien : 47 octets)')
    if bytes(rom[OFF:OFF + len(ORIG)]) != ORIG: sys.exit('l2c_build de reference differente')
    rom[OFF:OFF + len(code)] = code
    Path(rom_path).write_bytes(bytes(rom))
    print('v10 : l2c_build rapide (%d octets, ancien : 47) en $E2BF' % len(code))

if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else 'z88dk-z80asm')
