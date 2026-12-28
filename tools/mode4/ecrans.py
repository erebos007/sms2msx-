#!/usr/bin/env python3
"""Couleurs des ecrans fixes de src/backend/msx2plus/mode4_ecran.inc.

  ecrans.py [--copies] [--images IMAGES.bin] [--calques CALQUES.json] SORTIE.inc CAPTURE...

--copies : pour M4EC_COPIES de mode4_ecran.inc, aucune couleur de sprite dans l'entree 0, qui veut dire transparent.

--images : pour M4EC_IMAGES, chaque ecran deja converti et compresse, par banques de 16 Ko. Contient des dessins du jeu.

--calques, avec --images : dessins ajoutes par-dessus un ecran du jeu, un logo sur le titre par exemple. Liste de
{"fond": 16 couleurs SMS du decor de cet ecran, "x", "y", "lignes"} ; dans lignes, un caractere par pixel : rang de la couleur en
hexadecimal, ou "." pour laisser le jeu. Ils ne tiennent que sur des cases que le jeu ne redessine pas. Avec "nom", le dessin
n'est pas dans l'image : il est range a part, m4ec_NOM = y, x / 2, octets par ligne, lignes, octets de SCREEN 5 fond compris.

La SMS montre 32 couleurs, SCREEN 5 en a 16. Pour chaque ecran, reunit les couleurs toujours egales, fondus et
clignotements compris, puis, s'il en reste plus de 16, cherche une ligne ou changer de palette (coupe), et a defaut reunit les plus proches.
Une capture est une liste pickle d'images : (numero, VRAM de 16 Ko, 32 octets de CRAM, 11 registres du VDP, RAM), dont on
ne garde que celles qui changent. RAM : 256 octets, avec en $C0 les couleurs visees et en $E0 celles du moment."""
import json
import pickle
import sys
from collections import Counter
from functools import reduce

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


def lignes(v, r):
    """Pour chaque ligne, bits des 32 couleurs presentes."""
    memo = {}

    def tuile(t):
        if t not in memo:
            d = v[t * 32:t * 32 + 32]
            memo[t] = [sum(1 << c for c in {sum((d[y + p] >> i & 1) << p for p in range(4)) for i in range(8)})
                       for y in range(0, 32, 4)]
        return memo[t]
    s = [0] * 192
    for i in range(768):
        t = v[0x3800 + 2 * i] | v[0x3801 + 2 * i] << 8
        for y, q in enumerate(tuile(t & 511)):
            s[(i >> 5) * 8 + (7 - y if t & 0x400 else y)] |= q << (t >> 7 & 16)
    for i in range(64):
        y = v[0x3F00 + i]
        if y == 0xD0:
            break
        for j, q in enumerate(tuile(v[0x3F81 + 2 * i] | (r[6] & 4) << 6)):
            if y + 1 + j < 192:
                s[y + 1 + j] |= (q & 0xFFFE) << 16
    return s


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
    n, pal, lig = ecr.setdefault(k, (Counter(), {}, [0] * 192))
    vus, pas = set(), max(1, len(suite) // 400)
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
                lig[:] = [a | b for a, b in zip(lig, lignes(v, r))]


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


ZONE = 8                                                # lignes que prend le changement de palette


def coupe(n, pals, lig):
    """Deux palettes, exactes toutes les deux : 32 entrees MSX, 16 couleurs du haut, ligne, 16 du bas ; ou None."""
    g = {}
    for i in sorted(n):
        g.setdefault(tuple(p[i] for p in pals), []).append(i)
    g = list(g.values())
    ou = lambda l: reduce(int.__or__, l, 0)
    bons = {}
    for y in range(1, 192 - ZONE):
        haut, bas = ou(lig[:y + ZONE]) | 0x10001, ou(lig[y:]) | 0x10001
        t = [(sum(1 << i for i in q), max(q, key=lambda i: n[i])) for q in g]
        h, b = [bool(m & haut) for m, _ in t], [bool(m & bas) for m, _ in t]
        deux = [k for k in range(len(g)) if h[k] and b[k]]
        hs, bs = [k for k in range(len(g)) if h[k] and not b[k]], [k for k in range(len(g)) if b[k] and not h[k]]
        if len(deux) + max(len(hs), len(bs)) > 16:
            continue
        m, ch, cb = [0] * 32, [], []
        for r in range(16):
            a = deux[r] if r < len(deux) else hs[r - len(deux)] if r - len(deux) < len(hs) else None
            c = deux[r] if r < len(deux) else bs[r - len(deux)] if r - len(deux) < len(bs) else None
            ch.append(0 if a is None else t[a][1])
            cb.append(0 if c is None else t[c][1])
            for k in {a, c} - {None}:
                for i in g[k]:
                    m[i] = r
        for i in range(32):                             # couleurs jamais vues ici : la plus proche
            if i not in n:
                m[i] = min(range(len(deux) + max(len(hs), len(bs))), key=lambda r: sum(
                    w * (x - y) ** 2 for p, w in pals.items() for c in (ch[r], cb[r]) for x, y in zip(COMP[p[c]], COMP[p[i]])))
        bons[y] = m, ch, y, cb
    debuts = [y for y in bons if y - 1 not in bons]     # la plus longue suite de lignes possibles : le plus de marge
    return bons[max(debuts, key=lambda y: next(k for k in range(192) if y + k not in bons))] if bons else None


def liberer(n, m, *chefs):
    """Echange l'entree 0 avec une autre, sans couleur de sprite."""
    prises = {m[i] for i in range(17, 32) if n.get(i)}
    e = next((e for e in range(16) if e not in prises), None)
    if e is None:
        print('attention : aucune entree sans couleur de sprite, des pixels seront transparents')
        return
    m[:] = [{0: e, e: 0}.get(x, x) for x in m]
    for c in chefs:
        c[0], c[e] = c[e], c[0]


def suites(d):
    """Morceaux : 0 = fin ; 1 a 127 = octets tels quels ; 128 + n = n fois l'octet suivant."""
    r, brut, i = [], bytearray(), 0

    def vide():
        r.extend(bytes((len(brut[k:k + 127]),)) + brut[k:k + 127] for k in range(0, len(brut), 127))
        brut.clear()
    while i < len(d):
        n = 1
        while n < 127 and i + n < len(d) and d[i + n] == d[i]:
            n += 1
        if n > 3:
            vide()
            r.append(bytes((128 + n, d[i])))
        else:
            brut += d[i:i + n]
        i += n
    vide()
    return r + [b'\0']


def decor(v, m, calques=()):
    """Le decor seul, sans defilement : 256 lignes de SCREEN 5."""
    e = bytearray([m[0] * 17]) * 0x8000
    for i in range(896):
        t = v[0x3800 + 2 * i] | v[0x3801 + 2 * i] << 8
        for y in range(8):
            d = v[(t & 511) * 32 + 4 * (7 - y if t & 0x400 else y):][:4]
            q = [m[sum((d[p] >> (x if t & 0x200 else 7 - x) & 1) << p for p in range(4)) + (t >> 7 & 16)] for x in range(8)]
            a = (i >> 5) * 1024 + y * 128 + (i & 31) * 4
            e[a:a + 4] = bytes(q[k] << 4 | q[k + 1] for k in (0, 2, 4, 6))
    for q in calques:
        for y, l in enumerate(q['lignes'], q['y']):
            for x, c in enumerate(l, q['x']):
                if c != '.':
                    a, s = y * 128 + x // 2, 4 * (~x & 1)
                    e[a] = e[a] & 0xF0 >> s | m[int(c, 16)] << s
    return e


def image(v, m, calques=()):
    """Le decor, puis les noms."""
    return suites(decor(v, m, calques)) + suites(v[0x3800:0x3F00])


def a_part(v, m, q):
    """Un calque range a part, avec le fond autour, en octets entiers."""
    e = decor(v, m, [q])
    x, n, h = q['x'] // 2, max(map(len, q['lignes'])), len(q['lignes'])
    n = (q['x'] + n + 1) // 2 - x
    d = bytes((q['y'], x, n, h)) + b''.join(e[128 * y + x:128 * y + x + n] for y in range(q['y'], q['y'] + h))
    return f"m4ec_{q['nom']}:\n" + ''.join('        defb ' + ','.join(map(str, d[i:i + 32])) + '\n' for i in range(0, len(d), 32))


def signature(v):
    """Somme de quatre octets par tuile montree, puis ces tuiles par suites : nombre, premiere ; 0 a la fin."""
    t = sorted({(v[a] | v[a + 1] << 8) & 511 for a in range(0x3800, 0x3F00, 2)} & set(range(448)))
    r = bytearray((sum(v[32 * i + k] for i in t for k in (2, 11, 20, 29)) & 0xFFFF).to_bytes(2, 'little'))
    while t:
        n = next((k for k in range(1, len(t)) if t[k] != t[0] + k), len(t))
        n = min(n, 255)
        r += bytes((n, t[0] & 255, t[0] >> 8))
        t = t[n:]
    return bytes(r) + b'\0'


def ranger_images(fichier, prets, cartes, calques=()):
    d, t, apart, mis = bytearray(), '', {}, set()
    for (k, s), v in prets.items():
        if len(d) % 0x4000 + len(s) > 0x3FFF:           # la signature tient dans une banque
            d += b'\xff' * (-len(d) % 0x4000)
        t += f'        defw {cle(k)}\n        defb {len(d) >> 14}\n        defw {0x8000 + len(d) % 0x4000}\n'
        d += s
        ici = [(i, q) for i, q in enumerate(calques) if bytes(q['fond']) == k[:16]]
        mis |= {i for i, _ in ici}
        for i, q in ici:
            if 'nom' in q and i not in apart:
                apart[i] = a_part(v, cartes[k], q)
        for q in image(v, cartes[k], [q for _, q in ici if 'nom' not in q]):
            if len(d) % 0x4000 + len(q) > 0x3FFF:       # 128 : la suite est dans la banque suivante
                d += b'\x80'.ljust(0x4000 - len(d) % 0x4000, b'\xff')
            d += q
    assert len(mis) == len(calques), 'calque sans ecran'
    open(fichier, 'wb').write(d + b'\xff' * (-len(d) % 0x4000))
    print(len(prets), 'images pretes,', len(d), 'octets')
    return f'm4ec_images:\n        defb {len(prets)}\n' + t + ''.join(apart.values())


def main(sortie, *captures):
    copies, images, calques = False, None, []
    while sortie.startswith('--'):
        if sortie == '--images':
            images, *captures = captures
        if sortie == '--calques':
            f, *captures = captures
            calques = json.load(open(f))
        copies |= sortie == '--copies'
        sortie, *captures = captures
    ecr, prets, cartes = {}, {}, {}
    for c in captures:
        for s in ecrans(c):
            ajoute(ecr, s)
            _, v, _, _, ram = s[0]                      # motifs a l'allumage
            vise = ram[0xE0:0x100] if any(ram[0xE0:0x100]) else ram[0xC0:0xE0]
            prets.setdefault((bytes(x & 63 for x in vise), signature(v)), v)
    l = lambda b: '        defb ' + ','.join(map(str, b)) + '\n'
    cles = {cle(k) for k in ecr}
    assert len(cles) == len(ecr) < 256, 'deux ecrans ont la meme cle'
    t = 'm4ec_couleurs:\n' + ''.join(l(sum(([NIV[c & 3] << 4 | NIV[c >> 4], NIV[c >> 2 & 3]] for c in range(i, i + 8)), [])) for i in range(0, 64, 8))
    t += f'm4ec_cartes:\n        defb {len(ecr)}\n'
    pire, deux = [], []
    for k, (n, pals, lig) in ecr.items():
        for q in calques:                               # leurs couleurs comptent, meme si le jeu ne les montre pas
            if bytes(q['fond']) == k[:16]:
                for y, rang in enumerate(q['lignes'], q['y']):
                    for c in rang.replace('.', ''):
                        n[int(c, 16)] += 1
                        lig[y] |= 1 << int(c, 16)
        m, chefs, e = carte(n, pals)
        c = coupe(n, pals, lig) if e else None
        if c:
            m, chefs, y, bas = c
            if copies:
                liberer(n, m, chefs, bas)
            print(f'ecran {cle(k):5} : deux palettes, coupure ligne {y}, au lieu de {round(e)} pixels faux')
            deux.append(f'        defw {cle(k)}\n        defb {y}\n' + l(bas))
            e = 0
        elif copies:
            liberer(n, m, chefs)
        cartes[k] = m
        t += f'        defw {cle(k)}\n' + l(m) + l(chefs)
        pire.append(round(e))
    t += f'm4ec_coupes:\n        defb {len(deux)}\n' + ''.join(deux)
    if images:
        t += ranger_images(images, prets, cartes, calques)
    open(sortie, 'w').write(t)
    print(len(ecr), 'ecrans, pixels faux, en moyenne :', sorted(pire)[-8:])


if __name__ == '__main__':
    main(*sys.argv[1:])
