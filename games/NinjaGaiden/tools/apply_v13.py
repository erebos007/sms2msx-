#!/usr/bin/env python3
"""v13 : traitement differe des tuiles sales, applique a une ROM v12 (ou v10).
Usage : apply_v13.py <rom> [z88dk-z80asm]
- msx/v13/tile_throttle.asm (org $AA00) est ecrit dans la banque 51, zone libre apres la routine de recopie des noms ;
- l'appel `call $EA48` (pat_to_cells) de l'instantane du moteur est remplace par `call $AA00`.
Effet : les cellules dont le motif change (animations, HUD) ne sont redessinees qu'une presentation sur 3 ; les changements de noms restent immediats.
"""
import shutil, subprocess, sys, tempfile
from pathlib import Path

BANK = 51
CODE_OFF = BANK * 0x2000 + 0xA00
SEQ = bytes.fromhex('cb97320af0cd48eacdc5ea')

def main(rom_path, z80asm='z88dk-z80asm'):
    rom = bytearray(Path(rom_path).read_bytes())
    asm = Path(__file__).resolve().parent.parent / 'msx' / 'v13' / 'tile_throttle.asm'
    with tempfile.TemporaryDirectory() as t:
        shutil.copy(asm, t)
        r = subprocess.run([z80asm, '-b', 'tile_throttle.asm'], cwd=t, capture_output=True, text=True)
        out = Path(t) / 'tile_throttle.bin'
        if not out.exists(): sys.exit(r.stdout + r.stderr)
        code = out.read_bytes()
    if len(set(rom[CODE_OFF:CODE_OFF + 0x40])) != 1: sys.exit('zone $AA00 de la banque 51 non libre')
    if CODE_OFF + len(code) > (BANK + 1) * 0x2000: sys.exit('code hors banque')
    if bytes(rom).count(SEQ) != 1: sys.exit('appel pat_to_cells introuvable ou ambigu')
    i = bytes(rom).index(SEQ)
    if not BANK * 0x2000 <= i < (BANK + 1) * 0x2000: sys.exit('appel hors de la banque 51')
    call_off = i + 5
    if bytes(rom[call_off:call_off + 3]) != bytes.fromhex('cd48ea'): sys.exit('octets de l appel differents')
    rom[CODE_OFF:CODE_OFF + len(code)] = code
    rom[call_off:call_off + 3] = bytes.fromhex('cd00aa')
    Path(rom_path).write_bytes(bytes(rom))
    print('v13 : traitement differe des tuiles sales (%d octets en $AA00, appel patche en $%04X)' % (len(code), 0xA000 + (call_off - BANK * 0x2000)))

if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else 'z88dk-z80asm')
