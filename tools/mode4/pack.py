#!/usr/bin/env python3
"""Assemble une cartouche ASCII16 : pack.py CODE.bin SORTIE.rom ECRAN.bin [ECRAN.bin ...]"""
import sys

BANQUE = 0x4000


def main(code, sortie, *ecrans):
    c = bytearray(open(code, 'rb').read())
    if len(c) > BANQUE:
        sys.exit(f'code trop long : {len(c)} octets')
    c[16] = len(ecrans)
    rom = bytes(c).ljust(BANQUE, b'\xff')
    for e in ecrans:
        b = open(e, 'rb').read()
        if len(b) != BANQUE:
            sys.exit(f'{e} : {len(b)} octets au lieu de {BANQUE}')
        rom += b
    taille = 0x10000
    while taille < len(rom):
        taille *= 2
    open(sortie, 'wb').write(rom.ljust(taille, b'\xff'))


if __name__ == '__main__':
    if len(sys.argv) < 4:
        sys.exit(__doc__)
    main(*sys.argv[1:])
