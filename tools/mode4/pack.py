#!/usr/bin/env python3
"""Assemble une cartouche ASCII16 : pack.py CODE.bin SORTIE.rom FICHIER.bin [FICHIER.bin ...]

Chaque fichier occupe une ou plusieurs banques de 16 Ko. Le code recoit le nombre de fichiers en $4010, et s'il a
reserve la place (8 octets nuls), la premiere banque de chacun a partir de $4011.
"""
import sys

BANQUE = 0x4000


def main(code, sortie, *ecrans):
    c = bytearray(open(code, 'rb').read())
    if len(c) > BANQUE:
        sys.exit(f'code trop long : {len(c)} octets')
    c[16] = len(ecrans)
    place = c[17:25] == bytes(8)
    rom, debuts = b'', []
    for i, e in enumerate(ecrans):
        b = open(e, 'rb').read()
        if not b or len(b) % BANQUE:
            sys.exit(f'{e} : {len(b)} octets, pas un multiple de {BANQUE}')
        if place and i < 8:
            debuts.append(1 + len(rom) // BANQUE)
        rom += b
    c[17:17 + len(debuts)] = bytes(debuts)
    rom = bytes(c).ljust(BANQUE, b'\xff') + rom
    taille = 0x10000
    while taille < len(rom):
        taille *= 2
    open(sortie, 'wb').write(rom.ljust(taille, b'\xff'))


if __name__ == '__main__':
    if len(sys.argv) < 4:
        sys.exit(__doc__)
    main(*sys.argv[1:])
