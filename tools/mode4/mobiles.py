"""Choix des objets mobiles a dessiner en bitmap (mode4_mob.inc). Utilise par convert.py --mobiles.

Seulement pour une partie dont le decor ne defile pas en largeur : boss, gros tirs, flammes.
Le choix part du releve : a chaque tour, les poses qui evitent le plus de morceaux absents pour le temps de dessin qu'elles
coutent. Un petit tir suffit parfois, la ou redessiner le boss ralentirait tout. Viennent ensuite, tant qu'il reste de la VRAM, les poses larges du catalogue que le releve n'a pas montrees.

Fichier texte, une ligne par pose, la plus utile d'abord : pose, largeur, hauteur, dx, dy, x, y dans la page 3.
"""
import collections
import numpy as np

CASES = 8                   # objets a la fois (M4MOB_SLOTS)
LARGEUR, PIXELS = 64, 2816  # par pose (M4MOB_BUF)
PLANS = 8                   # du V9958, par ligne
REDUITE, TEMPS = .15, .01   # poids d'une image en couleurs reduites, et d'une milliseconde de dessin, contre un morceau absent


def ranger(poses, dessins):
    """Pose -> x, y dans une page de 256 x 256, par rangees de hauteurs voisines. S'arrete a la premiere qui deborde."""
    def essai(liste):
        r, x, y, haut = {}, 0, 0, 0
        for i in sorted(liste, key=lambda i: (-dessins[i][2].shape[0], i)):
            h, l = dessins[i][2].shape
            l += l & 1
            if x + l > 256:
                x, y, haut = 0, y + haut, 0
            r[i] = x, y
            x, haut = x + l, max(haut, h)
        return r if y + haut <= 256 else None
    garde, place = [], {}
    for i in poses:
        p = essai(garde + [i])
        if p:
            garde, place = garde + [i], p
    return garde, place


def choisir(jeu, images, premier=None, animees=()):
    """jeu : Poses, converties en plans. premier : les cles a partir de celle-ci sont le personnage principal, jamais dessine.
    animees : tuiles animees du decor ; une pose vue dessus n'est pas prise, le fond propre ne suit pas l'animation."""
    if len({int(g[8]) for _, _, _, g in images}) > 1:
        return []
    heros = {i for c, i in jeu.cles if premier is not None and c >= premier}

    _, v, _, g = images[-1]
    noms = v[0x3800:0x3F00].reshape(28, 32, 2).astype(int)
    noms = noms[..., 0] | (noms[..., 1] & 1) << 8
    cases = [((r * 8 - int(g[9])) % 224, c * 8) for r in range(28) for c in range(32) if noms[r, c] in animees]
    dessus = set()
    for i, y, x in {(i, y, x) for l in jeu.suivi for y, x, i in l} if cases else ():
        y0, x0, m = jeu.dessins[i]
        if any(r < y + y0 + m.shape[0] and y + y0 < r + 8 and c < x + x0 + m.shape[1] and x + x0 < c + 8 for r, c in cases):
            dessus.add(i)

    def lignes(o, v):
        y, x, i = o
        r = np.zeros(240, int)
        for dy, dx, k, _ in jeu.versions[i][v]:
            if -16 < x + dx < 256:
                r[max(0, y + dy):max(0, min(240, y + dy + 16))] += k
        return r
    memo = {}

    def lig(o, v):
        if (o, v) not in memo:
            memo[o, v] = lignes(o, v)
        return memo[o, v]
    zero = np.zeros(240, int)
    vues = [(l, [lig(o, 0) for o in l], [lig(o, 1) for o in l]) for l in jeu.suivi]
    vues = [q for q in vues if sum(q[1], zero).max() > PLANS]           # les autres ne deborderont pas davantage
    possible = lambda i: i not in heros and i not in dessus and jeu.dessins[i][2].shape[1] <= LARGEUR and (jeu.dessins[i][2].shape[1] + 1 & -2) * jeu.dessins[i][2].shape[0] <= PIXELS

    # Prix de chaque pose sur tout le releve : a chaque image ou elle bouge, fond + objet + recopie, et le travail du Z80
    prix, avant = collections.Counter(), set()
    for l in jeu.suivi:
        for o in l:
            if o not in avant:
                h, w = jeu.dessins[o[2]][2].shape
                prix[o[2]] += .4 + ((w + 8) * h * 4.1 + w * h * 5.6) / 1000            # millisecondes
        avant = set(l)

    def score(ch):
        """Images ou il manque un morceau, plus celles en couleurs reduites, plus le temps passe a dessiner."""
        s = sum(prix[i] for i in ch) * TEMPS
        for l, pleines, reduites in vues:
            t, u, n = zero.copy(), zero.copy(), 0
            for o, a, b in zip(l, pleines, reduites):
                if o[2] in ch and n < CASES:
                    n += 1
                else:
                    t += a
                    u += b
            s += REDUITE * (t.max() > PLANS) + (u.max() > PLANS)
        return s
    s0 = s = score(())
    ch = []
    while True:
        poids = collections.Counter()
        for l, pleines, _ in vues:
            t = sum((a for o, a in zip(l, pleines) if o[2] not in ch), zero)
            b = t > PLANS
            if b.any():
                for o, a in zip(l, pleines):
                    if possible(o[2]) and o[2] not in ch and a[b].any():
                        poids[o[2]] += int(a[b].max())
        q = [i for i, _ in poids.most_common(6)]
        if not q:
            break
        n, ajout = min([(score(ch + [i]), [i]) for i in q] + [(score(ch + q[:k]), q[:k]) for k in (2, 3, 4, 6)])
        if n >= s:
            break
        ch, s = ch + ajout, n
    for i in sorted(ch, key=lambda i: -prix[i]):                       # celles prises en groupe pour rien
        n = score([j for j in ch if j != i])
        if n <= s:
            ch, s = [j for j in ch if j != i], n
    if s > s0 / 2:
        return []
    large = {i: max(sum(k for dy, _, k, _ in v[0] if dy == y) for y, _, _, _ in v[0]) for i, v in enumerate(jeu.versions) if v[0]}
    boss = any(large[i] >= 5 for i in ch)
    ch += sorted((i for i, k in large.items() if boss and k >= 5 and i not in ch and possible(i)), key=lambda i: (-large[i], i))
    ch, place = ranger(ch[:120], jeu.dessins)
    print(f'{len(ch)} poses mobiles dessinees dans le decor : {s0:.0f} -> {s:.0f} points')
    r = []
    for i in ch:
        y0, x0, m = jeu.dessins[i]
        r.append((i, m.shape[1], m.shape[0], x0, y0, *place[i]))
    return r


def secours(jeu, images, premier=None):
    """Salle ou dessiner tout le temps couterait trop : les poses a garder pretes pour les images ou les versions reduites ne
    tiennent pas dans les 8 sprites par ligne. Les plus utiles d'abord. Rien si cela arrive a moins d'une image sur cent."""
    if len({int(g[8]) for _, _, _, g in images}) > 1:
        return []
    heros = {i for c, i in jeu.cles if premier is not None and c >= premier}
    possible = lambda i: i not in heros and jeu.dessins[i][2].shape[1] <= LARGEUR and (jeu.dessins[i][2].shape[1] + 1 & -2) * jeu.dessins[i][2].shape[0] <= PIXELS

    def lignes(o):
        y, x, i = o
        r = np.zeros(272, int)
        for dy, dx, k, _ in jeu.versions[i][1]:
            if -16 < x + dx < 256:
                r[max(0, y + dy + 16):max(0, y + dy + 32)] += k
        return r
    poids, vues = collections.Counter(), 0
    for l in jeu.suivi:
        q = [lignes(o) for o in l]
        t = sum(q, np.zeros(272, int))
        b = t > PLANS
        if b.any():
            vues += 1
            poids.update({o[2] for o, a in zip(l, q) if a[b].any() and possible(o[2])})
    if vues * 100 < len(jeu.suivi):
        return []
    ch, place = ranger([i for i, _ in poids.most_common(120)], jeu.dessins)
    print(f'{len(ch)} poses de secours en bitmap, pour {vues} images')
    return [(i, *jeu.dessins[i][2].shape[::-1], jeu.dessins[i][1], jeu.dessins[i][0], *place[i]) for i in ch]


def numeroter(parties, pris):
    """parties : (poses choisies, toutes les poses) par partie ; pris : poses qui ont deja un numero d'objet fixe.
    Pose -> numero de 128 a 255. Dans une partie, deux poses numerotees n'ont jamais le meme."""
    num = {}
    for choix, _ in parties:
        for i in choix:
            if i in num or i in pris:
                continue
            exclus = {num[j] for _, toutes in parties if i in toutes for j in toutes if j in num}
            num[i] = next(n for n in range(128, 256) if n not in exclus)
    return num
