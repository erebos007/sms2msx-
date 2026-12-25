#!/usr/bin/env python3
"""Compare deux passages de banc_ecrans.sh : temps d'apparition, images, changements de palette.

  compare_ecrans.py AVANT APRES     dossiers de sortie ; 1 si une image differe ou si rien n'est comparable"""
import sys
from pathlib import Path


def lire(texte):
    """images {pas: somme}, derniere image de chaque pas ; dessins [(pas, duree, attente)] ; retards {lignes: nombre} ; fini"""
    images, dessins, retards, fini = {}, [], {}, False
    for q in map(str.split, texte.splitlines()):
        if not q:
            continue
        if q[0] == 'I':
            images[int(q[1])] = q[2]
        elif q[0] == 'O':                       # VDP encore occupe : image non sure
            images.pop(int(q[1]), None)
        elif q[0] == 'A':
            dessins.append((int(q[1]), float(q[2]), float(q[3])))
        elif q[0] == 'C':
            retards[int(q[1])] = int(q[2])
        fini |= q[0] == 'FIN'
    return images, dessins, retards, fini


def ecarts(a, b):
    """pas montres dans les deux passages, et ceux dont l'image differe"""
    communs = sorted(a.keys() & b.keys())
    return communs, [p for p in communs if a[p] != b[p]]


def main(avant, apres):
    faute = False
    noms = sorted({f.stem for d in (avant, apres) for f in Path(d).glob('*.txt')})
    for n in noms:
        f = [Path(d) / f'{n}.txt' for d in (avant, apres)]
        if not all(x.exists() for x in f):
            print(f'{n} : absent d\'un des deux dossiers')
            faute = True
            continue
        (ia, da, ra, fa), (ib, db, rb, fb) = (lire(x.read_text()) for x in f)
        communs, autres = ecarts(ia, ib)
        t = ' ; '.join(f'{x[2]:.2f} -> {y[2]:.2f} s (dessin {x[1]:.2f} -> {y[1]:.2f})' for x, y in zip(da[:1], db[:1]))
        print(f'{n} : {t or "aucun premier dessin"} | {len(communs)} images comparees, {len(autres)} differentes'
              f'{" aux pas " + str(autres[:8]) if autres else ""}' + (f' | palette, lignes de retard {ra} -> {rb}' if ra or rb else ''))
        if len(da) != len(db):
            print(f'  premiers dessins : {len(da)} -> {len(db)}')
        if not (fa and fb):
            print('  passage pas termine')
        faute |= bool(autres) or not communs or not (fa and fb)
    return int(faute or not noms)


if __name__ == '__main__':
    sys.exit(main(*sys.argv[1:]))
