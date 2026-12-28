#!/usr/bin/env python3
"""Compare tour par tour le son d'un jeu sur SMS et sur MSX. Lance par banc_son.sh.

  compare_son.py programme SORTIE MUSIQUES BRUITAGES [ARRET]   quels sons demander, et quand (numeros separes par des virgules)
  compare_son.py compare SMS MSX psg|scc|ronde|fm                    1 si une difference"""
import sys
from collections import Counter

from timbres_scc import VOIX, niveaux

AY = [15, 14, 14, 13, 12, 12, 11, 10, 10, 9, 8, 8, 7, 6, 6, 0]
SCC = [15, 12, 9, 8, 6, 5, 4, 3, 2, 2, 2, 1, 1, 1, 1, 0]
RONDE = [niveaux(f) for _, _, f in VOIX]


def programme(sortie, musiques, bruitages, arret=''):
    """Chaque musique 24 s, chaque bruitage 2 s : seul, puis sur la deuxieme musique."""
    m, b = ([int(x, 0) for x in s.split(',') if x] for s in (musiques, bruitages))
    fin = [(int(arret, 0), 260)] if arret else []
    sons = [(x, 1200) for x in m] + fin + [(x, 110) for x in b] + [(m[min(1, len(m) - 1)], 100)] + [(x, 110) for x in b] + fin + [(0, 0)]
    t = 5
    with open(sortie, 'w') as f:
        for x, d in sons:
            f.write(f'{t} {x}\n')
            t += d


def octets(o):
    """Memoire de sn76489.inc -> hauteurs, volumes et bruit, comme ref_son."""
    return [o[i] & 15 | ((o[i + 8] & 63) << 4 if i in (0, 2, 4) else 0) for i in range(8)]


def ecarts(sms, msx, puce):
    e = Counter()
    for i in range(8):
        e[f'ecrit par le jeu, registre {i}'] += octets(msx[0])[i] != sms[i]
    ay, scc = msx[1], msx[2]
    if puce == 'fm':
        e['PSG ou SCC audible en FM'] += any(ay[8:11]) or any(scc[10:15])
        return e
    blanc = sms[6] & 4
    if puce in ('scc', 'ronde'):
        for v in range(3):
            h = scc[2 * v] | (scc[2 * v + 1] & 15) << 8
            e['hauteur SCC'] += sms[2 * v + 1] < 15 and h != max(sms[2 * v] - 1, 0)
            e['volume SCC'] += scc[10 + v] != (RONDE[v] if puce == 'ronde' else SCC)[sms[2 * v + 1]]
        e['bruit blanc'] += ay[10] != (AY[sms[7]] if blanc else 0)
        if puce == 'ronde':                             # doublures, une octave dessous
            for v in range(2):
                p, a = sms[2 * v], sms[2 * v + 1]
                a = a if p > 9 else 15
                h = scc[6 + 2 * v] | (scc[7 + 2 * v] & 15) << 8
                e['hauteur doublure'] += a < 15 and h != 2 * p - 1
                e['volume doublure'] += scc[13 + v] != RONDE[3 + v][a]
            e['bruit periodique demande'] += not blanc and sms[7] < 15
            return e
        e['bruit periodique'] += scc[13] != (0 if blanc else SCC[sms[7]])
    else:
        for v in range(3):
            h = ay[2 * v] | (ay[2 * v + 1] & 15) << 8
            e['hauteur PSG'] += sms[2 * v + 1] < 15 and h != sms[2 * v]
            e['volume PSG'] += ay[8 + v] != AY[min(sms[2 * v + 1], sms[7] if v == 2 else 15)]
    return e


def compare(sms, msx, puce):
    a = [list(map(int, l.split())) for l in open(sms)]
    b = [l.split('|') for l in open(msx)]
    t = [list(map(float, x[0].split())) for x in b]
    b = [[list(map(int, x.split())) for x in l[1:]] for l in b]
    e = Counter({'nombre de tours': len(a) != len(b)})
    for x, y in list(zip(a, b))[6:]:                    # avant : etat laisse par le demarrage
        e += ecarts(x, y, puce)
    if puce == 'fm':
        f, g = ([l.split() for l in open(x + '.fm') if int(l.split()[0]) > 4] for x in (sms, msx))
        e['ecritures FM'] += f != g
        print(f'{len(g)} ecritures FM, {len(f)} sur SMS')
    e = {k: int(v) for k, v in e.items() if v}
    ms = lambda i, j: 1000 * sum(x[j] - x[i] for x in t) / len(t)
    print(f'{len(b)} tours, {(len(t) - 1) / (t[-1][0] - t[0][0]):.2f} par seconde ; pilote {ms(0, 1):.2f} ms, envoi {ms(1, 2):.2f} ms ;',
          e or 'IDENTIQUE')
    return bool(e)


if __name__ == '__main__':
    if len(sys.argv) < 5 or sys.argv[1] not in ('programme', 'compare'):
        sys.exit(__doc__)
    sys.exit(globals()[sys.argv[1]](*sys.argv[2:]))
