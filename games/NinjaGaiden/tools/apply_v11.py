#!/usr/bin/env python3
"""v11 prototype 1 : rattrapage du defilement par R#18, applique a une ROM v10.
Usage : apply_v11.py <rom> [z88dk-z80asm]
- ecrit msx/v11/adjust_scroll.asm (org $A940) en banque 51 ;
- A003 (jp $A67B, entree de la bascule appelee a chaque IRQ) -> jp $A940 (adj_irq) ;
- A01B (call eng_dispatch $A065) -> call $A958 (adj_disp).
"""
import shutil, subprocess, sys, tempfile
from pathlib import Path

BANK = 51 * 0x2000

def main(rom_path, z80asm='z88dk-z80asm'):
    rom = bytearray(Path(rom_path).read_bytes())
    asm = Path(__file__).resolve().parent.parent / 'msx' / 'v11' / 'adjust_scroll.asm'
    with tempfile.TemporaryDirectory() as t:
        shutil.copy(asm, t)
        r = subprocess.run([z80asm, '-b', 'adjust_scroll.asm'], cwd=t, capture_output=True, text=True)
        out = Path(t) / 'adjust_scroll.bin'
        if not out.exists(): sys.exit(r.stdout + r.stderr)
        code = out.read_bytes()
    if set(rom[BANK + 0x940:BANK + 0x940 + len(code)]) != {0xFF}: sys.exit('zone $A940 de la banque 51 non libre')
    if bytes(rom[BANK + 3:BANK + 6]) != bytes.fromhex('c37ba6'): sys.exit('entree de bascule $A003 differente de la reference')
    if bytes(rom[BANK + 0x1B:BANK + 0x1E]) != bytes.fromhex('cd65a0'): sys.exit('appel eng_dispatch $A01B different de la reference')
    if code.find(bytes.fromhex('cd5ea9c365a0')) != 0x18: sys.exit('adj_disp ne se trouve plus en $A958')
    rom[BANK + 0x940:BANK + 0x940 + len(code)] = code
    rom[BANK + 3:BANK + 6] = bytes.fromhex('c340a9')
    rom[BANK + 0x1B:BANK + 0x1E] = bytes.fromhex('cd58a9')
    Path(rom_path).write_bytes(bytes(rom))
    print('v11 : rattrapage du defilement par R#18 (%d octets en banque 51, $A940)' % len(code))

if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else 'z88dk-z80asm')
