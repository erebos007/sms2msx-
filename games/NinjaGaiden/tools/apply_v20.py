#!/usr/bin/env python3
"""v20 : les marques de tuiles sales (mark_tdirty) allaient dans la table des cellules sales ($F900 + octet haut de l'adresse VRAM) au lieu de la table TDIRTY ($F980).
Consequence observee (v19, 3-1) : les 20 cellules d'indice egal aux 20 numeros de tuiles animees (0-7, 342-353) etaient recopiees a chaque presentation, a 98 % sans effet.
Correctif a l'echelle de l'etage 2 (meme taille) :
- mark_tdirty : adresse $F980 + octet haut ; au passage BITS n'est plus lu via HL (push/pop supprimes) ;
- ptb (boucle ptc_l) : la table des tuiles sales est lue en $F980 + (tuile >> 3) (`and $20` -> `or $80`).
Usage : apply_v20.py <rom>"""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import apply_v14 as v14

MT_HEAD = bytes.fromhex('7d070707e607')
MT_OLD = MT_HEAD + bytes.fromhex('5f1600e521c0fb197ee16c26f9b677') + bytes.fromhex('210af0cbd6c9')
MT_NEW = MT_HEAD + bytes.fromhex('f6c05f16fb1a6ccbfd26f9b677') + bytes(2) + bytes.fromhex('210af0cbd6c9')
PT_OLD = bytes.fromhex('7a0f0f0fe620b16f26f97ea0c1e1')
PT_NEW = bytes.fromhex('7a0f0f0ff680b16f26f97ea0c1e1')


def main(rom_path):
    rom = bytearray(Path(rom_path).read_bytes())
    if len(MT_OLD) != len(MT_NEW) or len(PT_OLD) != len(PT_NEW):
        sys.exit('motifs de tailles differentes')
    img = bytes(rom[v14.STAGE2:v14.STAGE2 + v14.STAGE2_LEN])
    o1 = v14.find_one(img, MT_OLD, 'corps de mark_tdirty')
    o2 = v14.find_one(img, PT_OLD, 'boucle ptc_l de ptb')
    rom[v14.STAGE2 + o1:v14.STAGE2 + o1 + len(MT_NEW)] = MT_NEW
    rom[v14.STAGE2 + o2:v14.STAGE2 + o2 + len(PT_NEW)] = PT_NEW
    Path(rom_path).write_bytes(bytes(rom))
    print('v20 : table de tuiles sales en $F980 (mark_tdirty $%04X, ptb $%04X dans l etage 2), %d + %d octets remplaces' % (0xE000 + o1, 0xE000 + o2, len(MT_NEW), len(PT_NEW)))


if __name__ == '__main__':
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(sys.argv[1])
