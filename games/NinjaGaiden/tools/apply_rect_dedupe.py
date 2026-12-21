#!/usr/bin/env python3
"""v16 : cellules redessinees sans doublon dans les listes de restauration des pages (msx/v13/rect_dedupe.asm, org $A940 en banque 51).
Usage : apply_rect_dedupe.py <rom> [z88dk-z80asm]
Remplace les 3 premiers octets de L_A511 du moteur v5 ($A511 : inc hl / ld a,(hl) / cp $38) par JP $A940. L_A511 est appelee deux fois par cellule
(listes $EC00 et $EC80) ; la routine de remplacement n'ajoute pas une entree (x, y) deja presente. Le depassement (56 entrees) invalide toujours la page."""
import shutil, subprocess, sys, tempfile
from pathlib import Path

BANK_OFF = 51 * 0x2000
ENTRY = BANK_OFF + 0x511
ORIG = bytes.fromhex('237efe38')
NEW = bytes.fromhex('c340a9')
CODE_OFF = BANK_OFF + 0x940
LIMIT = BANK_OFF + 0xA00


def main(rom_path, z80asm='z88dk-z80asm'):
    rom = bytearray(Path(rom_path).read_bytes())
    asm = Path(__file__).resolve().parent.parent / 'msx' / 'v13' / 'rect_dedupe.asm'
    with tempfile.TemporaryDirectory() as t:
        shutil.copy(asm, t)
        r = subprocess.run([z80asm, '-b', 'rect_dedupe.asm'], cwd=t, capture_output=True, text=True)
        out = Path(t) / 'rect_dedupe.bin'
        if not out.exists():
            sys.exit(r.stdout + r.stderr)
        code = out.read_bytes()
    if CODE_OFF + len(code) > LIMIT:
        sys.exit('rect_dedupe trop grand : %d octets' % len(code))
    if bytes(rom[ENTRY:ENTRY + 4]) != ORIG:
        sys.exit('L_A511 de reference differente (%s)' % bytes(rom[ENTRY:ENTRY + 4]).hex())
    if set(rom[CODE_OFF:CODE_OFF + len(code)]) != {0xFF}:
        sys.exit('zone $A940 de la banque 51 non libre')
    rom[CODE_OFF:CODE_OFF + len(code)] = code
    rom[ENTRY:ENTRY + 3] = NEW
    Path(rom_path).write_bytes(bytes(rom))
    print('v16 : rect_dedupe (%d octets en $A940), L_A511 -> JP $A940' % len(code))


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else 'z88dk-z80asm')
