#!/usr/bin/env python3
"""v18 : ajoute le code de la table de bits (msx/v18/engine_ext.asm, org $AE00 en banque 51) a la ROM.
Usage : apply_v18.py <rom> <z88dk-z80asm> <engine.map modifie> <engine_orig.map>
Verifie d'abord que toutes les etiquettes du moteur d'origine sont restees a la meme adresse (sauf L_A511, L_A523, L_A527 supprimees).
Le run du 22/12 (matin) teste v18 + md_room (v14_ram.asm / v15_ram.asm : file pleine = conversion de la seule tuile la plus ancienne) avec la sonde enrichie."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import apply_v14 as v14

EXT_ADDR = 0xAE00
LST1 = 0xEDD1
GONE = {'L_A511', 'L_A523', 'L_A527'}
NEED = ('L_A4C6', 'L_A087', 'L_A085', 'L_A58A', 'L_A1FC', 'L_A438', 'eng_s6_issue')


def main(rom_path, z80asm, map_new, map_old):
    rom = bytearray(Path(rom_path).read_bytes())
    new, old = v14.read_map(map_new), v14.read_map(map_old)
    for k, a in old.items():
        if k not in GONE and new.get(k) != a:
            sys.exit('etiquette deplacee : %s %s -> %s' % (k, hex(a), hex(new[k]) if k in new else 'absente'))
    for k in NEED:
        if k not in new:
            sys.exit('etiquette absente du moteur modifie : ' + k)
    hdr = ''.join('%-14s equ $%04X\n' % (k, new[k]) for k in NEED)
    body = (Path(__file__).resolve().parent.parent / 'msx' / 'v18' / 'engine_ext.asm').read_text()
    code, m = v14.assemble(z80asm, 'engine_ext.asm', hdr + body)
    for k, off in (('lst_ix', 0), ('cell_pre', 3), ('cell_phase', 6), ('full_pre', 9), ('cell_mark', 12)):
        if k not in m or code[off] != 0xC3 or code[off + 1] | (code[off + 2] << 8) != m[k]:
            sys.exit('table de sauts de engine_ext.asm incoherente pour ' + k)
    if len(code) > 0x200:
        sys.exit('engine_ext trop grand : %d octets' % len(code))
    base = v14.BANK * 0x2000 + (EXT_ADDR - 0xA000)
    if len(set(rom[base:base + 0x200])) != 1:
        sys.exit('zone $AE00 de la banque 51 non libre')
    img = bytes(rom[v14.STAGE2:v14.STAGE2 + v14.STAGE2_LEN])
    i = v14.find_one(img, bytes.fromhex('2100ad1120ed01'), 'init v15')
    end = 0xED20 + (img[i + 7] | (img[i + 8] << 8))
    if end > LST1:
        sys.exit('le code RAM v15 deborde sur la liste de sprites $EDD1 (fin $%04X)' % end)
    rom[base:base + len(code)] = code
    Path(rom_path).write_bytes(bytes(rom))
    print("v18 : table de bits (%d octets en $AE00), code RAM v15 jusqu'a $%04X, listes de sprites $FB78 et $EDD1" % (len(code), end))


if __name__ == '__main__':
    if len(sys.argv) != 5:
        sys.exit(__doc__)
    main(*sys.argv[1:5])
