#!/usr/bin/env python3
"""Ou passe le temps du Z80 : releves de profil.tcl -> ms par pas de 20 ms, par routine.

  profil.py RELEVE[,RELEVE...] ZONE...
  ZONE : nom:banque:debut:fin:table[:section]   adresses en hexadecimal, banque 0 hors de $4000-$7FFF ; table de z88dk-z80asm

Le temps d'une routine ne comprend pas celles qu'elle appelle. Un releve toutes les 0,237 ms : ne pas lire sous 0,05 ms."""
import bisect
import re
import sys
from collections import Counter


def etiquettes(carte, section=''):
    q = []
    for l in open(carte):
        m = re.match(r'(\w+)\s*=\s*\$(\w+) ; addr, \w+, *\w*, \w*, (\w*),', l)
        if m and (not section or m[3] == section):
            q.append((int(m[2], 16), m[1]))
    return sorted(q)


def nommer(zones, b, p):
    for nom, banque, debut, fin, q in zones:
        if b == banque and debut <= p < fin:
            i = bisect.bisect_right(q, (p, '~')) - 1
            return nom, q[i][1] if i >= 0 else f'{p:04X}'
    return 'autre', f'banque {b}' if b else 'RAM'


def bilan(releves, zones):
    """-> par zone et par routine, une liste de ms par pas de 20 ms, un nombre par releve."""
    z, r = {}, {}
    for i, d in enumerate(releves):
        t = sum(n for *_, n in d)
        c, e = Counter(), Counter()
        for b, p, n in d:
            k = nommer(zones, b, p)
            c[k[0]] += 20 * n / t
            e[' '.join(k)] += 20 * n / t
        for x, y in ((z, c), (r, e)):
            for k, v in y.items():
                x.setdefault(k, [0] * len(releves))[i] = v
    return z, r


def main(fichiers, *args):
    zones = []
    for a in args:
        nom, b, d, f, carte, *s = a.split(':')
        zones.append((nom, int(b), int(d, 16), int(f, 16), etiquettes(carte, *s)))
    fichiers = fichiers.split(',')
    z, r = bilan([[tuple(map(int, l.split(','))) for l in open(f)] for f in fichiers], zones)
    print('ms par pas de 20 ms :', *fichiers)
    for t, n in ((z, 99), (r, 40)):
        for k, v in sorted(t.items(), key=lambda x: -sum(x[1]))[:n]:
            print(f'{k:40}', *(f'{x:6.2f}' for x in v))
        print()


if __name__ == '__main__':
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    main(*sys.argv[1:])
