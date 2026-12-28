#!/usr/bin/env python3
"""Personnages communs a plusieurs parties d'un jeu, ranges une seule fois. Pour une cartouche de taille normale.

  commun.py carte CARTE.json "NOM=RELEVES.dump;IMAGE;CATALOGUE.bin" ... [--exactes 2,3,4,5,6] [--secondes 45]
  commun.py poses DOSSIER CARTE.json NOM=DOSSIER_PARTIE ...

carte : choisit, pour toutes les parties a la fois, l'entree de palette MSX de chacune des 15 couleurs de sprites SMS
(plusieurs couleurs peuvent partager une entree), puis les 16 couleurs de chaque partie. --exactes : couleurs de sprites
a rendre sans ecart partout (le heros) ; c'est alors le decor qui s'adapte.
Passer ensuite CARTE.json a convert.py, pour chaque partie : --carte CARTE.json --nom NOM.

poses : lit cat.bin, index.txt et fixes.bin de chaque partie, et ecrit dans DOSSIER :
  poses.bin   banques de poses (format : sprites.py)
  poses.idx   une ligne « cle adresse » par pose : l'adresse de sa fiche, a donner a m4spr_pose
  NOM.fix     objets fixes de la partie, avec des numeros communs a toutes
  NOM.mob     objets mobiles dessines dans le decor (mobiles.txt, facultatif) : nombre, puis par pose : numero, adresse de
              sa fiche, x et y dans la page 3, largeur, hauteur, dx, dy. Le numero est dans l'octet d'avant la fiche
"""
import argparse
import json
import multiprocessing
import struct
import sys
import time
from pathlib import Path
import numpy as np
import mobiles
import sprites
from convert import DIST, NSWAP, POIDS_SPRITES, choisir, ecran_sms, lire_catalogue, motifs, pixels_sprites, releves

D = DIST.astype(np.float64)


def usage(arg):
    """Couleurs employees par le decor, le HUD et les sprites d'une partie."""
    nom, dump, tick, cat, exactes = arg
    tous = list(releves(dump))
    cram = next(r[2] for r in tous if r[0] == tick)
    memes = [r for r in tous if (r[2] == cram).all()]
    decor, hud, sp = np.zeros(64), np.zeros(64), np.zeros(32)
    for _, v, c, g in memes[::max(1, len(memes) // 40)]:
        e, h = c[ecran_sms(v, g, 16 + (g[7] & 15))], 16 if g[0] & 0x40 else 0
        hud += np.bincount(e[:h].ravel(), minlength=64)
        decor += np.bincount(e[h:].ravel(), minlength=64)
        sp += pixels_sprites(v, g)
    vus = np.zeros(16)
    for _, _, _, tuiles in lire_catalogue(cat)[1]:
        t = b''.join(tuiles)
        for i in range(0, len(t), 16384):
            q = t[i:i + 16384]
            vus += np.bincount(motifs(np.frombuffer(q.ljust(16384, b'\0'), np.uint8))[:len(q) // 32].ravel(), minlength=16)
    vus[0] = 0
    s = sp[16:] * POIDS_SPRITES                       # le releve, plus un peu de tout ce que le jeu peut montrer
    s += vus / max(1, vus.sum()) * max(s.sum(), decor.sum()) * .2
    s[0] = 0
    s[exactes] *= 50
    cand = np.nonzero(decor + np.bincount(cram[16:], s, 64))[0]
    if 0 not in cand:
        cand = np.append(0, cand)
    return dict(nom=nom, cram=cram, decor=decor, hud=hud, s=s, cand=cand, noir=int(np.nonzero(cand == 0)[0][0]),
                cout=(s[:, None] * D[cram[16:]])[:, cand], ecart=D[:, cand], n=decor.sum())


def ajuster(q, carte, p):
    """Descente : change une couleur a la fois tant que l'ecart total baisse. p : 16 numeros dans q['cand'], p[0] = noir."""
    g = np.zeros((16, len(q['cand'])))
    np.add.at(g, carte, q['cout'])
    p, total = p.copy(), np.inf
    while True:
        x = q['ecart'][:, p]
        for e in range(1, 16):
            x[:, e] = 1e9
            p[e] = int((q['decor'] @ np.minimum(x.min(1)[:, None], q['ecart']) + g[e]).argmin())
            x[:, e] = q['ecart'][:, p[e]]
        n = float(q['decor'] @ x.min(1) + g[np.arange(16), p].sum())
        if n >= total - 1e-6:
            return n / q['n'], p
        total = n


def depart(q, carte, r):
    g = np.zeros((16, len(q['cand'])))
    np.add.at(g, carte, q['cout'])
    return np.array([q['noir']] + [int(g[e].argmin()) if g[e].any() and r.random() < .9 else int(r.integers(len(q['cand'])))
                                   for e in range(1, 16)])


def meilleure(q, carte, r, essais):
    return min((ajuster(q, carte, depart(q, carte, r)) for _ in range(essais)), key=lambda x: x[0])


def chercher(arg):
    """Recuit : deplace ou echange des couleurs de sprites entre les entrees."""
    parties, graine, duree = arg
    r, t0 = np.random.default_rng(graine), time.time()
    carte = np.array([0] + (r.integers(0, 16, 15).tolist() if graine else list(range(1, 16))))
    etat = [meilleure(q, carte, r, 6) for q in parties]
    total = sum(e[0] for e in etat)
    best = total, carte.copy()
    while (f := (time.time() - t0) / duree) < 1:
        c = carte.copy()
        if r.random() < .75:
            c[r.integers(1, 16)] = r.integers(0, 16)
        else:
            a, b = r.integers(1, 16, 2)
            c[a], c[b] = c[b], c[a]
        neuf = [min(ajuster(q, c, e[1]), ajuster(q, c, depart(q, c, r)), key=lambda x: x[0]) for q, e in zip(parties, etat)]
        n = sum(e[0] for e in neuf)
        if n <= total or r.random() < np.exp((total - n) / (len(parties) * 3 * (1 - f) ** 2 + 1e-9)):
            carte, etat, total = c, neuf, n
            if n < best[0]:
                best = n, c.copy()
    return best


def carte(sortie, parties, exactes, secondes):
    q = [p.split('=', 1) + [exactes] for p in parties]
    parties = [(nom, *(lambda t: (t[0], int(t[1]), t[2]))(reste.split(';')), e) for nom, reste, e in q]
    with multiprocessing.Pool(8) as pool:
        u = pool.map(usage, parties)
        essais = sorted(pool.map(chercher, [(u, g, secondes) for g in range(8)]), key=lambda x: x[0])
    c, r = essais[0][1], np.random.default_rng(0)
    pal = []
    for q in u:
        _, p = meilleure(q, c, r, 60)
        pal.append(q['cand'][p])
    # Numeros des entrees : le moins de plans par ligne ; 4 entrees de suite inutiles au HUD dans chaque partie
    toutes = {}
    for q, p in zip(u, parties):
        for cle, poids, pa, ti in lire_catalogue(p[3])[1]:
            a = toutes.get((pa, ti), (cle, 0))
            toutes[pa, ti] = cle, a[1] + poids
    jeu = sprites.Poses([], {}, c, [(cle, w, *k) for k, (cle, w) in toutes.items()], True)
    garde = [((q['hud'] > 0) @ (DIST == 0)[:, p] if q['hud'].any() else np.zeros(16)) for q, p in zip(u, pal)]

    def penalite(place):
        n = 0
        for g in garde:
            v = [0] * 16
            for a, e in enumerate(place):
                v[e] = int(g[a])
            n += min(sum(v[i:i + NSWAP]) for i in range(1, 17 - NSWAP))
        return 2000 * n
    place = jeu.ordre(penalite)
    c = [0] + [int(place[e]) for e in c[1:]]
    pal = {q['nom']: [int(p[place.index(e)]) for e in range(16)] for q, p in zip(u, pal)}
    json.dump({'carte': c, 'palettes': pal}, open(sortie, 'w'))
    print('entree de chaque couleur de sprite :', c)
    print('partie : ecart moyen du decor, des sprites ; entre parentheses, palette propre a la partie')
    for q in u:
        p, sp = pal[q['nom']], np.bincount(q['cram'][16:], q['s'], 64)
        v = choisir(q['decor'] + sp, 16, (0,))
        print(q['nom'], '%.1f %.1f (%.1f %.1f)' % (
            q['decor'] @ D[:, p].min(1) / q['n'], sum(q['s'][i] * D[q['cram'][16 + i], p[c[i]]] for i in range(16)) / q['s'].sum(),
            q['decor'] @ D[:, v].min(1) / q['n'], sp @ D[:, v].min(1) / sp.sum()),
            '' if all(D[q['cram'][16 + i], p[c[i]]] == 0 for i in exactes) else 'COULEUR EXACTE NON TENUE')


def feuille(toutes, c):
    """Dessins de toutes les poses, pour mode4_immo.inc : fiches de 8 octets, puis les pages 2 et 3 de la VRAM."""
    d = [sprites.dessin(pa, ti) for pa, ti in toutes]
    assert len(d) < 256, 'plus de 255 poses'
    page, fiches = np.zeros((512, 256), np.uint8), bytearray(2048)
    x = y = h = 0
    for i in sorted(range(len(d)), key=lambda i: -d[i][2].shape[0]):
        y0, x0, m = d[i]
        a, b = m.shape
        if x + b > 256:
            x, y, h = 0, y + h, 0
        if y % 256 + a > 256:
            x, y = 0, 256
        if y + a > 512:
            print('immobiles : dessin sans place, il restera en sprites')
            fiches[8 * i + 8:8 * i + 16] = bytes((0, 0, 2, 127, 0, 1, 1, 0))
            continue
        page[y:y + a, x:x + b] = np.where(m < 0, 0, np.array(c)[m])
        fiches[8 * i + 8:8 * i + 16] = struct.pack('<BBBbbBBB', x, y & 255, 2 + (y >> 8), x0, y0, b & 255, a, 0)
        x, h = x + b, max(h, a)
    n = -(-(y + h) // 128)
    b = (page[:, 0::2] << 4 | page[:, 1::2])[:128 * n].tobytes()
    print(f'immobiles : {len(d)} dessins, {y + h} lignes, {n + 1} banques')
    return (bytes(fiches) + bytes((n,))).ljust(0x4000, b'\xff') + b


def poses(sortie, fichier, parties, immobiles=False):
    c, sortie = json.load(open(fichier))['carte'], Path(sortie)
    toutes, cle_num, dossiers, secours = {}, {}, [], set()
    for p in parties:
        nom, d = p.split('=', 1)
        d = Path(d)
        for cle, poids, pa, ti in lire_catalogue(d / 'cat.bin')[1]:
            i = toutes.setdefault((pa, ti), len(toutes))
            if cle_num.setdefault(cle, i) != i:
                sys.exit(f'cle {cle:X} : deux dessins differents')
        locaux = {}
        for l in open(d / 'index.txt'):
            if l[0].isdigit():
                k, n = map(int, l.split())
                locaux.setdefault(n, cle_num[k])
        mob = open(d / 'mobiles.txt').read().split('\n') if (d / 'mobiles.txt').exists() else []
        if mob[:1] == ['secours']:                    # voir mode4_mob.inc
            secours.add(nom)
            del mob[0]
        mob = [list(map(int, l.split())) for l in mob if l]
        dossiers.append((nom, (d / 'fixes.bin').read_bytes(), locaux, [[locaux[q[0]]] + q[1:] for q in mob]))
    fixes = {}
    for nom, b, locaux, _ in dossiers:
        b = bytearray(b)
        for i in range(b[0]):
            n = locaux[b[2 + 8 * i]]
            b[2 + 8 * i] = fixes.setdefault(n, len(fixes) + 1)
        (sortie / f'{nom}.fix').write_bytes(b)
    assert len(fixes) < 128
    num = mobiles.numeroter([([q[0] for q in mob], set(locaux.values())) for _, _, locaux, mob in dossiers], fixes)
    jeu = sprites.Poses([], {}, np.array(c), [(0, 1, *k) for k in toutes], True)
    ref = np.zeros((16, 16))
    pal = list(json.load(open(fichier))['palettes'].values())
    for p in pal:                                     # ecart moyen entre deux entrees, sur toutes les parties
        ref += DIST[np.ix_(p, p)] / len(pal)
    plans = jeu.convertir(list(range(16)), ref)
    if immobiles:                                     # tous les dessins ont un numero
        assert not num and not fixes
        fixes = {i: i + 1 for i in range(len(toutes))}
        (sortie / 'immo.bin').write_bytes(feuille(toutes, c))
    b, adresses = jeu.banques(plans, {**num, **fixes})
    for nom, _, _, mob in dossiers:
        mob = [q for q in mob if q[0] in num]
        (sortie / f'{nom}.mob').write_bytes(bytes((len(mob) | (nom in secours and 128),)) + b''.join(
            struct.pack('<BHBBBBbb', num[i], adresses[i], x, y, l, h, x0, y0) for i, l, h, x0, y0, x, y in mob))
    (sortie / 'poses.bin').write_bytes(b)
    (sortie / 'poses.idx').write_text(''.join(f'{k} {adresses[i]}\n' for k, i in sorted(cle_num.items())))
    print(f'{len(toutes)} poses, {len(plans)} plans, {len(fixes)} poses fixes, {len(num)} mobiles, {len(b) // 16384} banques')


if __name__ == '__main__':
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    s = a.add_subparsers(dest='action', required=True)
    q = s.add_parser('carte')
    q.add_argument('sortie')
    q.add_argument('parties', nargs='+')
    q.add_argument('--exactes', type=lambda t: [int(x) for x in t.split(',')], default=[])
    q.add_argument('--secondes', type=float, default=45)
    q = s.add_parser('poses')
    q.add_argument('sortie')
    q.add_argument('carte')
    q.add_argument('parties', nargs='+')
    q.add_argument('--immobiles', action='store_true', help='ecrit aussi immo.bin, pour mode4_immo.inc')
    o = a.parse_args()
    carte(o.sortie, o.parties, o.exactes, o.secondes) if o.action == 'carte' else poses(o.sortie, o.carte, o.parties, o.immobiles)
