#!/usr/bin/env python3
"""v13 : dedoublonnage de la liste de rectangles de restauration du moteur (banque 51), appliquee a une ROM v12.
Usage : apply_v13.py <rom> [z88dk-z80asm]
- assemble msx/v13/rect_dedupe.asm (org $A940) et l'ecrit en banque 51 ;
- remplace les 3 premiers octets de L_A511 ($A511 : inc hl / ld a,(hl) / cp $38) par JP $A940.
"""
import shutil, subprocess, sys, tempfile
from pathlib import Path

BANK = 51 * 0x2000
HOOK_OFF = BANK + 0x511
ORIG = bytes.fromhex('237efe38')
NEW_ADDR = 0xA940

def main(rom_path, z80asm='z88dk-z80asm'):
    rom = bytearray(Path(rom_path).read_bytes())
    asm = Path(__file__).resolve().parent.parent / 'msx' / 'v13' / 'rect_dedupe.asm'
    with tempfile.TemporaryDirectory() as t:
        shutil.copy(asm, t)
        r = subprocess.run([z80asm, '-b', 'rect_dedupe.asm'], cwd=t, capture_output=True, text=True)
        out = Path(t) / 'rect_dedupe.bin'
        if not out.exists(): sys.exit(r.stdout + r.stderr)
        code = out.read_bytes()
    off = BANK + (NEW_ADDR - 0xA000)
    if off + len(code) > 52 * 0x2000: sys.exit('routine trop grande pour la banque 51')
    if bytes(rom[HOOK_OFF:HOOK_OFF + 4]) != ORIG: sys.exit('debut de L_A511 different de la reference : %s' % bytes(rom[HOOK_OFF:HOOK_OFF + 8]).hex())
    if set(rom[off:off + len(code)]) != {0xFF}: sys.exit('zone $A940 de la banque 51 non libre')
    rom[off:off + len(code)] = code
    rom[HOOK_OFF:HOOK_OFF + 3] = bytes([0xC3, NEW_ADDR & 0xFF, NEW_ADDR >> 8])
    Path(rom_path).write_bytes(bytes(rom))
    print('v13 : dedoublonnage des rectangles de restauration (%d octets en banque 51, $A940), saut en $A511' % len(code))

if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else 'z88dk-z80asm')
