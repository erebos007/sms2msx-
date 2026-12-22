#!/usr/bin/env python3
"""v19 : interface VDP du moteur, R#15 fixe a 2 pendant une session (msx/v19/engine_ext19.asm, org $AF90 en banque 51), appliquee a une ROM v18.
Usage : apply_v19.py <rom> <z88dk-z80asm> <engine.map modifie>
Patches de meme taille dans la banque 51 :
- $A000 : jp eng_loop -> jp $AF90 ; $A003 : jp $A67B -> jp $AF93 ;
- toutes les `call $E9DD` du moteur (7) et de la table v18 en $AE00 (1) -> call $AF96 ;
- le corps de eng_vdp_status (20 octets) -> in a,($99) / ld c,a / ret ;
- l'unique `call $EAC5` du moteur (remap) -> call $AF99."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import apply_v14 as v14

EXT_ADDR = 0xAF90
EXT_SIZE = 0x70
V18_ADDR = 0xAE00
ENG_END = 0x0760
STATUS_OLD = bytes.fromhex('3e02d3993e8fd399db994fafd3993e8fd39979c9')
STATUS_NEW = bytes.fromhex('db994fc9') + bytes(16)


def occ(buf, pat):
    out, i = [], buf.find(pat)
    while i >= 0:
        out.append(i)
        i = buf.find(pat, i + 1)
    return out


def main(rom_path, z80asm, map_new):
    rom = bytearray(Path(rom_path).read_bytes())
    new = v14.read_map(map_new)
    for k in ('eng_loop', 'eng_vdp_status'):
        if k not in new:
            sys.exit('etiquette absente du moteur : ' + k)
    eng = v14.BANK * 0x2000
    body = (Path(__file__).resolve().parent.parent / 'msx' / 'v19' / 'engine_ext19.asm').read_text()
    code, m = v14.assemble(z80asm, 'engine_ext19.asm', 'ENG_LOOP equ $%04X\n' % new['eng_loop'] + body)
    for k, off in (('enter0', 0), ('enter3', 3), ('busyf', 6), ('remapr', 9)):
        if k not in m or code[off] != 0xC3 or code[off + 1] | (code[off + 2] << 8) != m[k]:
            sys.exit('table de sauts de engine_ext19.asm incoherente pour ' + k)
    if m['enter0'] != EXT_ADDR + 12 or len(code) > EXT_SIZE:
        sys.exit('engine_ext19 : disposition inattendue (%d octets, enter0=$%04X)' % (len(code), m['enter0']))
    base = eng + (EXT_ADDR - 0xA000)
    if set(rom[base:base + EXT_SIZE]) != {0xFF}:
        sys.exit('zone $%04X de la banque 51 non libre (octets differents de $FF)' % EXT_ADDR)
    if bytes(rom[eng:eng + 3]) != bytes([0xC3]) + v14.le(new['eng_loop']):
        sys.exit('entree $A000 : jp eng_loop attendu')
    if bytes(rom[eng + 3:eng + 6]) != bytes([0xC3, 0x7B, 0xA6]):
        sys.exit('entree $A003 : jp $A67B attendu')
    s = eng + (new['eng_vdp_status'] - 0xA000)
    if bytes(rom[s:s + len(STATUS_OLD)]) != STATUS_OLD:
        sys.exit('corps de eng_vdp_status inattendu')
    busy = bytes([0xCD, 0xDD, 0xE9])
    n_eng = occ(bytes(rom[eng:eng + ENG_END]), busy)
    ext18 = eng + (V18_ADDR - 0xA000)
    n_ext = occ(bytes(rom[ext18:ext18 + 0x200]), busy)
    n_rem = occ(bytes(rom[eng:eng + ENG_END]), bytes([0xCD, 0xC5, 0xEA]))
    if len(n_eng) != 7 or len(n_ext) != 1 or len(n_rem) != 1:
        sys.exit('appels inattendus : call $E9DD moteur=%d (7 attendus), table v18=%d (1), call $EAC5=%d (1)' % (len(n_eng), len(n_ext), len(n_rem)))
    rom[base:base + len(code)] = code
    rom[eng:eng + 3] = bytes([0xC3]) + v14.le(EXT_ADDR)
    rom[eng + 3:eng + 6] = bytes([0xC3]) + v14.le(EXT_ADDR + 3)
    rom[s:s + len(STATUS_NEW)] = STATUS_NEW
    for i in n_eng:
        rom[eng + i + 1:eng + i + 3] = v14.le(EXT_ADDR + 6)
    for i in n_ext:
        rom[ext18 + i + 1:ext18 + i + 3] = v14.le(EXT_ADDR + 6)
    for i in n_rem:
        rom[eng + i + 1:eng + i + 3] = v14.le(EXT_ADDR + 9)
    Path(rom_path).write_bytes(bytes(rom))
    print('v19 : interface VDP du moteur (R#15 fixe a 2 en session) : %d appels a $E9DD remplaces (moteur) + %d (table v18), statut en $%04X, %d octets en $%04X' %
          (len(n_eng), len(n_ext), new['eng_vdp_status'], len(code), EXT_ADDR))


if __name__ == '__main__':
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    main(*sys.argv[1:4])
