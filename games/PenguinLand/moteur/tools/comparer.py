#!/usr/bin/env python3
"""RAM du jeu, pas a pas : ref_sms contre banc.tcl ; puis vitesse et images montrees.

  comparer.py REFERENCE SORTIE_DU_BANC [ADRESSES_HEXA...]     prefixes des fichiers

Hors comparaison : la pile ($C000-$C0FF), la table des sprites et son compteur ($C300-$C3DF, $C146), que le jeu ne relit
jamais et que la version MSX ne remplit pas dans un niveau, le pilote de son ($DD00-$DFFF), qui avance a chaque VBlank et non a chaque pas,
et les adresses donnees en plus."""
import struct
import sys


def main(ref, msx, *sauf):
    a, b = open(ref + '.ram', 'rb').read(), open(msx + '.trace', 'rb').read()
    n = min(len(a), len(b)) // 8192
    garde = [i for i in range(0x100, 0x1D00) if not (0x300 <= i < 0x3E0 or i == 0x146) and 0xC000 + i not in {int(x, 16) for x in sauf}]
    masque = bytearray(8192)
    for i in garde:
        masque[i] = 255
    masque, faux, premier = int.from_bytes(masque, 'little'), {}, None
    for t in range(n):
        x, y = a[8192 * t:8192 * t + 8192], b[8192 * t:8192 * t + 8192]
        if (int.from_bytes(x, 'little') ^ int.from_bytes(y, 'little')) & masque:
            d = [i for i in garde if x[i] != y[i]]
            premier = premier if premier is not None else (t, [f'{0xC000 + i:04X}:{x[i]:02X}/{y[i]:02X}' for i in d[:12]])
            for i in d:
                faux[i] = faux.get(i, 0) + 1
    print(f'{n} pas compares, {len(garde)} octets chacun :', 'IDENTIQUES' if not faux else f'{len(faux)} adresses differentes')
    if faux:
        print('  premier ecart, pas', *premier)
        print('  ', ' '.join(f'{0xC000 + i:04X}x{k}' for i, k in sorted(faux.items(), key=lambda q: -q[1])[:16]))
    log = [l.split() for l in open(msx + '.log')]
    p = [(int(l[1]), int(l[4]), float(l[5])) for l in log if l[0] == 'P']
    v = [(int(l[1]), int(l[3]), int(l[4]), int(l[5]), float(l[6])) for l in log if l[0] == 'V']
    img = struct.unpack(f'<{n}I', open(ref + '.img', 'rb').read()[:4 * n])
    for s, nom in ((1, 'ecrans fixes'), (0, 'niveau')):
        q = [k for k in range(1, n - 1) if p[k][1] == p[k + 1][1] == s]
        d = sorted(p[k + 1][2] - p[k][2] for k in q)
        i = [(x, y) for x, y in zip(v, v[1:]) if x[1] == y[1] == s and x[2] and y[2]]
        if d and i:
            t = sum(y[4] - x[4] for x, y in i)
            print(f'{nom} : {len(d)} pas en {sum(d):.1f} s, {2 * sum(img[k + 1] - img[k] for k in q) / sum(d):.1f} % de la vitesse de la SMS a 50 Hz ; '
                  f'{sum(x[0] != y[0] for x, y in i) / t:.1f} images par seconde ; pas le plus long {1000 * d[-1]:.0f} ms')
    print('dessins inconnus :', max([q[3] for q in v] or [0]), '; pas du jeu :', len(p))


main(*sys.argv[1:])
