#!/usr/bin/env python3
"""Couleurs des ecrans fixes de src/backend/msx2plus/mode4_ecran.inc.

  ecrans.py SORTIE.inc CAPTURE...

La SMS montre 32 couleurs, SCREEN 5 en a 16. Pour chaque ecran, reunit les couleurs toujours egales, fondus et
clignotements compris, puis, s'il en reste plus de 16, les plus proches, en comptant les pixels.
Une capture est une liste pickle d'images : (numero, VRAM de 16 Ko, 32 octets de CRAM, 11 registres du VDP, RAM), dont on
ne garde que celles qui changent. RAM : 256 octets, avec en $C0 les couleurs visees et en $E0 celles du moment."""
import pickle
import sys
from collections import Counter

NIV = (0, 2, 5, 7)


def cle(p):
    h = 0
    for c in p:
        h = h * 3 + (c & 63) & 0xFFFF
    return h


def usage(v, r):
    """Pixels de chacune des 32 couleurs a l'ecran."""
    n, memo = Counter(), {}

    def tuile(t):
        if t not in memo:
            c = Counter()
            d = v[t * 32:t * 32 + 32]
            for y in range(0, 32, 4):
                for i in range(8):
                    c[sum((d[y + p] >> i & 1) << p for p in range(4))] += 1
            memo[t] = c
        return memo[t]
    for t, k in Counter(v[0x3800 + i] | v[0x3801 + i] << 8 for i in range(0, 1536, 2)).items():
        for c, q in tuile(t & 511).items():
            n[c + 16 * (t >> 11 & 1)] += q * k
    for i in range(64):
        y = v[0x3F00 + i]
        if y == 0xD0:
            break
        if not 0xC0 <= y < 0xF8:
            for c, q in tuile(v[0x3F81 + 2 * i] | (r[6] & 4) << 6).items():
                if c:
                    n[c + 16] += q
    return n


def ecrans(capture):
    """Suites d'images entre un allumage, ou un changement des couleurs visees, et le suivant."""
    suite = []
    for e in pickle.load(open(capture, 'rb')):
        if e[3][1] & 0x40:
            if suite and suite[-1][4][0xC0:0xE0] != e[4][0xC0:0xE0]:
                yield suite
                suite = []
            suite.append(e)
        elif suite:
            yield suite
            suite = []
    if suite:
        yield suite


def ajoute(ecr, suite):
    ram = suite[0][4]
    vise = ram[0xE0:0x100] if any(ram[0xE0:0x100]) else ram[0xC0:0xE0]
    k = bytes(c & 63 for c in vise)
    n, pal = ecr.setdefault(k, (Counter(), {}))
    vus, pas = set(), max(1, len(suite) // 40)
    for i, (f, v, c, r, _) in enumerate(suite):
        if i or len(suite) == 1:                        # la premiere peut porter encore les couleurs d'avant
            q = bytes(x & 63 for x in c)
            pal[q] = pal.get(q, 0) + (suite[i + 1][0] - f if i + 1 < len(suite) else 1)
        if i % pas == 0 or i == len(suite) - 1:
            h = hash(v)
            if h not in vus:
                vus.add(h)
                for x, q in usage(v, r).items():
                    n[x] = max(n[x], q)


COMP = [[c >> s & 3 for s in (0, 2, 4)] for c in range(64)]


def carte(n, pals):
    """32 entrees MSX, 16 couleurs SMS, erreur. pals : images ou chaque palette est restee."""
    n[16] += 200                                        # le bord
    n[0] += 200
    essais = [essai(n, p, k) for p in (pals, dict.fromkeys(pals, 1)) for k in (0, 2, 8)]

    def faux(e):                                        # pixels faux x duree ; double si la couleur ne bouge pas de meme
        m, chefs, _ = e
        t = 0
        for i, q in n.items():
            c = chefs[m[i]]
            if c != i:
                d = [([x - y for x, y in zip(COMP[p[i]], COMP[p[c]])], w) for p, w in pals.items()]
                t += q * sum(w for x, w in d if any(x)) * (2 if len({tuple(x) for x, _ in d}) > 2 else 1)
        return t / sum(pals.values())
    m, chefs, _ = min(essais, key=faux)
    return m, chefs, faux((m, chefs, 0))


def essai(n, pals, k):
    """Reunit d'abord les couleurs toujours egales, puis les plus proches ; k : prix d'un mouvement different."""
    total = sum(pals.values())

    def dist(a, b):
        e = [[x - y for x, y in zip(COMP[p[a]], COMP[p[b]])] for p in pals]
        m = [sum(x * t for x, t in zip(c, pals.values())) / total for c in zip(*e)]
        return sum(t * sum(x * x + k * (x - y) ** 2 for x, y in zip(l, m)) for l, t in zip(e, pals.values())) / total
    suites = {i: tuple(p[i] for p in pals) for i in range(32)}
    g = {}
    for i in sorted(n):
        g.setdefault(suites[i], []).append(i)
    g, err = list(g.values()), 0
    poids = lambda q: sum(n[i] for i in q)
    chef = lambda q: max(q, key=lambda i: n[i])
    while len(g) > 16:
        e, a, b = min((dist(chef(x), chef(y)) * min(poids(x), poids(y)), i, j)
                      for i, x in enumerate(g) for j, y in enumerate(g) if i < j)
        g[a] = g[a] + g.pop(b)
        err += e
    g.sort(key=min)
    m = [0] * 32
    for r, q in enumerate(g):
        for i in q:
            m[i] = r
    for i in range(32):                                 # couleurs jamais vues ici : la plus proche
        if i not in n:
            m[i] = min(range(len(g)), key=lambda r: dist(chef(g[r]), i))
    return m, [chef(q) for q in g] + [0] * (16 - len(g)), err


def main(sortie, *captures):
    ecr = {}
    for c in captures:
        for s in ecrans(c):
            ajoute(ecr, s)
    l = lambda b: '        defb ' + ','.join(map(str, b)) + '\n'
    cles = {cle(k) for k in ecr}
    assert len(cles) == len(ecr) < 256, 'deux ecrans ont la meme cle'
    t = 'm4ec_couleurs:\n' + ''.join(l(sum(([NIV[c & 3] << 4 | NIV[c >> 4], NIV[c >> 2 & 3]] for c in range(i, i + 8)), [])) for i in range(0, 64, 8))
    t += f'm4ec_cartes:\n        defb {len(ecr)}\n'
    pire = []
    for k, (n, pals) in ecr.items():
        m, chefs, e = carte(n, pals)
        t += f'        defw {cle(k)}\n' + l(m) + l(chefs)
        pire.append(round(e))
    open(sortie, 'w').write(t)
    print(len(ecr), 'ecrans, pixels faux, en moyenne :', sorted(pire)[-8:])


if __name__ == '__main__':
    main(*sys.argv[1:])
