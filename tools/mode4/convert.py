#!/usr/bin/env python3
"""Decor SMS mode 4 -> banque de 16 Ko pour src/backend/msx2plus/mode4_bg.inc (MSX2+, SCREEN 5).

  convert.py ECRAN.dump IMAGE SORTIE.bin [--ref REFERENCE.png] [--prev PREVISION.png] [--parcours RUN.bin [--fin N]]
             [--objets JEU.objs --poses POSES.bin] [--catalogue CATALOGUE.bin [--index INDEX.txt]]

ECRAN.dump vient de screen_dump.c ; IMAGE est le numero d'un de ses releves. Les autres releves de meme palette
servent a choisir les 16 couleurs. REFERENCE = decor vu sur SMS, PREVISION = decor attendu sur MSX (256 x 192).
Les sorties contiennent des graphismes du jeu : ne pas les publier.

Banque, vue en $8000 :
  $8000  4096 o  nom SMS sur 12 bits -> numero de cellule
  $9000  1792 o  table de noms
  $9700    32 o  palette du terrain (R et B, puis G)
  $9720    32 o  palette du HUD verrouille : seules 4 entrees de suite different
  $9740     6 o  nombre de cellules (0 = 256), camera X (- registre 8), decalage Y (registre 9), couleur du bord,
                 drapeaux (bit 0 = HUD verrouille, bit 1 = 8 pixels de gauche masques), premiere entree changee
  $9746    18 o  premiere cellule animee (255 = aucune), 0, puis par groupe anime (8 au plus) : premiere cellule, nombre
                 de cellules n ; la phase p d'une cellule c est la cellule c + p x n
  $9758    32 o  indice CRAM (0-31) dont vient chaque couleur : terrain, puis HUD ; 255 = aucun. Pour recalculer la
                 palette quand le jeu change la sienne
  $9800          cellules 8 x 8, 4 bits par pixel, 32 octets chacune, 256 au plus

--parcours : les images IMAGE a N se suivent (PAS = 1 dans screen_dump). SORTIE contient alors les cellules de tout le
parcours, et RUN.bin le defilement a rejouer par tests/msx2plus/replay.asm, en une ou plusieurs banques :
  $8000     1 o  nombre de palettes ; $8002 : adresse du premier pas (premiere banque seulement)
  $8040    64 o  par palette : terrain, puis HUD
  puis, par image : drapeaux (bit 0 = colonne, 1 = palette, 2 = HUD, 3 = tuiles animees, 6 = suite en $8000 de la banque suivante, 7 = fin),
  camera X, [palette], [colonne, 22 noms], nombre d'objets, puis par objet : pose, x et y sur 16 bits,
  [nombre de cases du HUD, puis position et nom], [nombre de groupes animes, puis groupe et phase]

--objets : personnages (format : sprites.py).

--catalogue : ce que le jeu peut afficher en plus du parcours releve, pour une version jouable. Fiches a la suite :
  u8 1 (HUD) ou 2 (terrain), u16 nom SMS sur 12 bits, 32 octets de tuile
  u8 3 (pose), u32 cle choisie par le jeu, u32 poids (images d'affichage), u8 p, p fois i8 dy, i8 dx, u8 tuile, p x 32 octets de tuile
--carte CARTE.json --nom NOM : couleurs et places choisies par commun.py pour plusieurs parties ; les poses sont alors
rangees par commun.py, pas ici.
--sources FICHIER : de quoi refaire les cellules depuis les tuiles SMS : entree MSX des 32 couleurs CRAM pour le terrain,
puis pour le HUD, puis par cellule : 32 octets de tuile, 1 octet (bits 0-2 = miroirs et palette du nom SMS, bit 7 = HUD).
--animations : tuiles animees du decor, d'apres la ROM du jeu, au lieu de les reconnaitre sur le releve. Une ligne
« groupe phase tuile contenu » par dessin (32 octets en hexadecimal).
--index : une ligne « cle numero » par pose du catalogue, puis « anim groupe phase tuile contenu » par tuile animee.

Non gere : colonnes de droite verrouillees (bit 7 du registre 0), registres changes en cours d'image, priorite du
decor sur les sprites.
"""
import argparse
import json
import struct
import sys
import numpy as np
import sprites
from PIL import Image

NSWAP = 4            # entrees de palette changees entre le HUD et le terrain
POIDS_SPRITES = 8    # un pixel de sprite compte autant que 8 pixels de decor dans le choix des couleurs
NIV = (0, 2, 5, 7)   # niveau SMS (2 bits) -> niveau MSX (3 bits)
REC = 4 + 16384 + 32 + 16


def releves(chemin):
    d = open(chemin, 'rb').read()
    for o in range(0, len(d) - REC + 1, REC):
        r = d[o:o + REC]
        yield (int.from_bytes(r[:4], 'little'), np.frombuffer(r, np.uint8, 16384, 4),
               np.frombuffer(r, np.uint8, 32, 16388) & 63, np.frombuffer(r, np.uint8, 16, 16420))


def motifs(vram):
    """512 tuiles 8x8 en indices 0..15."""
    b = np.unpackbits(vram.reshape(512, 8, 4)[..., None], axis=-1)
    return b[:, :, 0] | b[:, :, 1] << 1 | b[:, :, 2] << 2 | b[:, :, 3] << 3


def cellule(tuiles, nom):
    """Indices CRAM 0..31 d'une cellule du decor."""
    c = tuiles[nom & 511]
    if nom & 0x200:
        c = c[:, ::-1]
    if nom & 0x400:
        c = c[::-1]
    return c + (16 if nom & 0x800 else 0)


def noms(vram, regs):
    b = (int(regs[2]) & 14) << 10
    n = vram[b:b + 0x700].astype(int)
    return (n[0::2] | n[1::2] << 8).reshape(28, 32)


def ecran_sms(vram, regs, bord):
    """Decor SMS 256x192 en indices CRAM, sans sprites."""
    t, n = motifs(vram), noms(vram, regs)
    plan = np.block([[cellule(t, n[r, c]) for c in range(32)] for r in range(28)])
    y = (np.arange(192) + regs[9]) % 224
    e = plan[y]
    e[16:] = np.roll(e[16:], regs[8], axis=1)
    if not regs[0] & 64:
        e[:16] = np.roll(e[:16], regs[8], axis=1)
    if regs[0] & 32:
        e[:, :8] = bord
    return e


def pixels_sprites(vram, regs):
    """Nombre de pixels par indice CRAM 16..31 (sans tenir compte du masquage)."""
    t, n = motifs(vram), np.zeros(32, np.int64)
    sat, base = (int(regs[5]) & 126) << 7, 256 if regs[6] & 4 else 0
    for i in range(64):
        y = vram[sat + i]
        if y == 0xD0:
            break
        if y < 191:
            h = np.bincount(t[base + vram[sat + 129 + 2 * i]].ravel(), minlength=16)
            h[0] = 0
            n[16:] += h
    return n


def lab(c):
    rgb = np.array([(c >> (2 * k) & 3) / 3 for k in range(3)])
    l = np.where(rgb > .04045, ((rgb + .055) / 1.055) ** 2.4, rgb / 12.92)
    xyz = np.array([[.4124, .3576, .1805], [.2126, .7152, .0722], [.0193, .1192, .9505]]) @ l / [.9505, 1, 1.089]
    f = np.where(xyz > .008856, np.cbrt(xyz), 7.787 * xyz + 16 / 116)
    return np.array([116 * f[1] - 16, 500 * (f[0] - f[1]), 200 * (f[1] - f[2])])


LAB = np.array([lab(c) for c in range(64)])
DIST = ((LAB[:, None] - LAB[None]) ** 2).sum(-1)


def choisir(poids, k, fixes=()):
    """k couleurs SMS minimisant l'ecart pondere ; `fixes` sont imposees. Echanges locaux, departs multiples."""
    util = [c for c in range(64) if poids[c]]
    if len(set(util) | set(fixes)) <= k:
        return sorted(set(util) | set(fixes))
    cout = lambda s: float((DIST[:, s].min(1) * poids).sum())
    libres = [c for c in util if c not in fixes]
    rng, best = np.random.default_rng(1), None
    for _ in range(12):
        s = list(fixes) + [int(c) for c in rng.choice(libres, k - len(fixes), replace=False)]
        v, mieux = cout(s), True
        while mieux:
            mieux = False
            for i in range(len(fixes), k):
                for c in libres:
                    if c not in s:
                        q = s[:i] + [c] + s[i + 1:]
                        w = cout(q)
                        if w < v - 1e-9:
                            s, v, mieux = q, w, True
        if best is None or v < best[0]:
            best = (v, s)
    return sorted(best[1])


def msx(c):
    r, g, b = (NIV[c >> (2 * k) & 3] for k in range(3))
    return bytes((r << 4 | b, g))


def rgb(c, niv=(0, 85, 170, 255)):
    return [niv[c >> (2 * k) & 3] for k in range(3)]


def recolorer(vers, base, cram, poids):
    """Palette MSX pour une autre CRAM, sans changer les cellules : meilleure couleur de chaque groupe d'indices."""
    p = list(base)
    for e in range(16):
        g = np.nonzero(vers == e)[0]
        if len(g):
            p[e] = int((DIST[:, cram[g]] * (poids[g] + 1e-3)).sum(1).argmin())
    return p


def parcours(images, sortie, v_ter, v_hud, pal, pal_hud, verrou, suivi, phases):
    """Ecrit le defilement : une colonne au plus par image, rangees 2 a 23."""
    p_ter, p_hud = np.zeros(32), np.zeros(32)
    for _, v, _, g in images[::max(1, len(images) // 40)]:
        e = ecran_sms(v, g, 16 + (g[7] & 15))
        h = 16 if verrou else 0
        p_hud += np.bincount(e[:h].ravel(), minlength=32)
        p_ter += np.bincount(e[h:].ravel(), minlength=32)
    palettes, flux, avant, colonnes, maj = {}, [], None, 0, 0
    for t, ((f, v, c, g), objets) in enumerate(zip(images, suivi)):
        n, d = noms(v, g), 0
        k = c.tobytes()
        if k not in palettes:
            a, b = (pal, pal_hud) if not palettes else (recolorer(v_ter, pal, c, p_ter), recolorer(v_hud, pal_hud, c, p_hud))
            a, b = list(a), list(b)
            palettes[k] = len(palettes), b''.join(map(msx, a)) + b''.join(map(msx, b))
        fin = b''
        if avant is not None:
            if avant[1] != k:
                d, fin = 2, bytes((palettes[k][0],))
            ch = np.nonzero((n[2:24] != avant[0][2:24]).any(0))[0]
            if len(ch) > 1:
                sys.exit(f'image {f} : {len(ch)} colonnes changees, une seule geree')
            if len(ch):
                d, colonnes = d | 1, colonnes + 1
                fin += bytes((int(ch[0]),)) + n[2:24, ch[0]].astype('<u2').tobytes()
            fin += bytes((len(objets),)) + b''.join(struct.pack('<Bhh', i, x, y) for y, x, i in objets)
            if verrou:
                cases = np.nonzero((n[:2] != avant[0][:2]).ravel())[0]
                if len(cases):
                    d, maj = d | 4, maj + 1
                    fin += bytes((len(cases),)) + b''.join(struct.pack('<BH', p, n[p >> 5, p & 31]) for p in cases.tolist())
            change = [(j, p[t]) for j, p in enumerate(phases) if p[t] != p[t - 1]]
            if change:
                d, fin = d | 8, fin + bytes((len(change),)) + bytes(x for q in change for x in q)
            flux.append(bytes((d, -int(g[8]) & 255)) + fin)
        avant = n, k
    flux.append(b'\x80\0')
    if len(palettes) > 8:
        sys.exit(f'{len(palettes)} palettes, 8 au plus')
    b = bytearray(0x40)
    b[0], b[2:4] = len(palettes), (0x8040 + 64 * len(palettes)).to_bytes(2, 'little')
    b += b''.join(p for _, p in palettes.values())
    rom = b''
    for e in flux:
        if len(b) + len(e) > 0x3FFE:
            rom += bytes(b + b'\x40\0').ljust(0x4000, b'\xff')
            b = bytearray()
        b += e
    rom += b.ljust(0x4000, b'\xff')
    open(sortie, 'wb').write(rom)
    print(f'parcours : {len(images)} images, {colonnes} colonnes, {maj} mises a jour du HUD, {len(palettes)} palettes, {len(rom) // 16384} banques')


def lire_catalogue(chemin):
    d, p, cases, poses = open(chemin, 'rb').read(), 0, [], []
    while p < len(d):
        if d[p] < 3:
            z, nom = struct.unpack_from('<BH', d, p)
            cases.append((z - 1, nom, d[p + 3:p + 35]))
            p += 35
        else:
            cle, poids, k = struct.unpack_from('<IIB', d, p + 1)
            p += 10
            parties = tuple(struct.unpack_from('<bbB', d, p + 3 * i) for i in range(k))
            p += 3 * k
            poses.append((cle, poids, parties, tuple(d[p + 32 * i:p + 32 * i + 32] for i in range(k))))
            p += 32 * k
    return cases, poses


def origine(v, p, cram, poids):
    """Pour chaque entree MSX, l'indice CRAM qui lui donne sa couleur ; 255 = aucun."""
    r = bytearray(b'\xff' * 16)
    for e in range(16):
        g = [i for i in range(32) if v[i] == e and cram[i] == p[e]] or [i for i in range(32) if cram[i] == p[e]]
        if g:
            r[e] = max(g, key=lambda i: poids[i])
    return bytes(r)


def octets(q):
    return (q[:, 0::2] << 4 | q[:, 1::2]).tobytes()


def animations(images, vus, animes):
    """Groupes de tuiles du terrain qui changent ensemble : [noms, dessins de chaque phase, phase a chaque image]."""
    groupes = {}
    for x in sorted({n & 511 for n in animes if n in vus[1] and n not in vus[0]}):
        etats, suite = {}, []
        for _, v, _, _ in images:
            suite.append(etats.setdefault(v[32 * x:32 * x + 32].tobytes(), len(etats)))
        groupes.setdefault(tuple(suite), []).append((x, list(etats)))
    r = []
    for suite, tuiles in groupes.items():
        liste = sorted(n for n in vus[1] if n & 511 in dict(tuiles) and n not in vus[0])
        n = max(suite) + 1
        if len(r) == 8 or n * len(liste) > 96:
            continue
        contenus = [{x: motifs(np.frombuffer(e[p] + bytes(32 * 511), np.uint8))[0] for x, e in tuiles} for p in range(n)]
        r.append((liste, contenus, suite, [{x: e[p] for x, e in tuiles} for p in range(n)]))
    return r


def animations_rom(images, vus, chemin):
    """Comme animations(), mais les groupes et leurs dessins viennent d'un fichier."""
    lus = {}
    for l in open(chemin):
        g, p, x, t = l.split()
        lus.setdefault(int(g), {}).setdefault(int(p), {})[int(x)] = bytes.fromhex(t)
    r = []
    for g, phases in sorted(lus.items()):
        phases = [phases[p] for p in range(len(phases))]
        liste = sorted(n for n in vus[1] if n & 511 in phases[0] and n not in vus[0])
        if not liste:
            continue
        utiles = {n & 511 for n in liste}
        phases = [{x: t for x, t in d.items() if x in utiles} for d in phases]
        contenus = [{x: motifs(np.frombuffer(t + bytes(32 * 511), np.uint8))[0] for x, t in d.items()} for d in phases]
        suite, p = [], 0
        for _, v, _, _ in images:
            p = next((i for i, d in enumerate(phases) if all(v[32 * x:32 * x + 32].tobytes() == t for x, t in d.items())), p)
            suite.append(p)
        r.append((liste, contenus, suite, phases))
    if len(r) > 8:
        sys.exit('plus de 8 groupes animes')
    return r


def main(dump, tick, sortie, reference=None, prevision=None, run=None, fin=None, objets=None, poses=None, fixes=None,
         catalogue=None, index=None, carte=None, sources=None, anims=None, mobiles=None, premier=None):
    tous = list(releves(dump))
    choix = [r for r in tous if r[0] == tick]
    if not choix:
        sys.exit(f'image {tick} absente du releve ; presentes : ' + ' '.join(str(r[0]) for r in tous[:40]))
    gf, vram, cram, regs = choix[0]
    if regs[0] & 128:
        sys.exit('colonnes de droite verrouillees (bit 7 du registre 0) : non gere')
    if not regs[0] & 4:
        sys.exit('cette image n est pas en mode 4')
    verrou, defile_y = bool(regs[0] & 64), int(regs[9]) % 224
    bord = 16 + (regs[7] & 15)

    # Couleurs : usage du terrain, du HUD et des sprites sur l'acte, pour les images qui ont la palette du tick demande
    terrain, hud = np.zeros(64), np.zeros(64)
    memes = [r for r in tous if (r[2] == cram).all()]
    for _, v, c, g in memes[::max(1, len(memes) // 40)]:
        e = c[ecran_sms(v, g, 16 + (g[7] & 15))]
        h = 16 if verrou else 0
        hud += np.bincount(e[:h].ravel(), minlength=64)
        terrain += np.bincount(e[h:].ravel(), minlength=64)
        np.add.at(terrain, c, pixels_sprites(v, g) * POIDS_SPRITES)
    pal = choisir(terrain, 16, (0,))   # noir impose : entree 0
    pal += [0] * (16 - len(pal))
    if carte:
        pal = carte[1]

    images = [r for r in tous if r[0] >= tick and (fin is None or r[0] <= fin)] if run or fin else choix
    if (run or fin) and [r[0] for r in images] != list(range(tick, tick + len(images))):
        sys.exit('images non consecutives : relever avec PAS = 1')

    # HUD : NSWAP entrees de suite remplacees, la ou le HUD en a le moins besoin
    cout = lambda s: float((DIST[:, s].min(1) * hud).sum())

    def palette_hud(p, debut):
        q = list(p)
        for i in range(debut, debut + NSWAP):
            q[i] = min(np.nonzero(hud)[0], key=lambda c: cout(q[:i] + [int(c)] + q[i + 1:]))
        return [int(c) for c in q]

    suivi, jeu = [[]] * len(images), None
    cases, en_plus = lire_catalogue(catalogue) if catalogue else ([], [])
    if objets:
        jeu = sprites.Poses(images, sprites.lire(objets),
                            np.array(carte[0]) if carte else DIST[:, pal].argmin(1)[cram][16:], en_plus, bool(en_plus) and not run)
        suivi = jeu.suivi
        garde, memo = (hud > 0) @ (DIST == 0)[:, pal], {}   # couleurs du terrain dont le HUD se sert

        def penalite(place):
            """Un HUD infidele coute cher : au moins 4 entrees de suite doivent lui etre inutiles."""
            if not verrou:
                return 0
            u = [0] * 16
            for c, e in enumerate(place):
                u[e] = int(garde[c])
            return 2000 * min(sum(u[i:i + NSWAP]) for i in range(1, 17 - NSWAP))
        place = list(range(16)) if carte else jeu.ordre(penalite)
        pal = [pal[place.index(e)] for e in range(16)]
    debut = 1
    if verrou:
        debut = min(range(1, 17 - NSWAP), key=lambda i: cout(palette_hud(pal, i)))
    pal_hud = palette_hud(pal, debut) if verrou else list(pal)

    vers = lambda p: DIST[:, p].argmin(1)[cram].astype(np.uint8)   # indice CRAM -> entree MSX
    v_ter, v_hud = vers(pal), vers(pal_hud)
    if verrou:                      # a couleur egale, une entree fixe : les autres changent pendant la derniere ligne du HUD
        d = DIST[:, pal_hud].astype(float)
        d[:, debut:debut + NSWAP] += 1e-6
        v_hud = d.argmin(1)[cram].astype(np.uint8)

    # Stock : cellules distinctes apres conversion. Le terrain passe apres le HUD, et l'emporte en cas de conflit.
    n, stock, table = noms(vram, regs), {}, bytearray(4096)
    vus = [{}, {}, {}]                      # nom -> motif : HUD, terrain, hors ecran
    animes, conflits = set(), 0
    for _, v, _, g in images:
        m, t, o = noms(v, g), None, v[:16384].reshape(512, 32)
        for r in range(28):
            y = (8 * r - int(g[9])) % 224
            z = 0 if verrou and y < 16 else 1 if y < 192 or y > 216 else 2
            for nom in set((m[r] & 0xFFF).tolist()):
                k = o[nom & 511].tobytes()
                a = vus[z].get(nom)
                if a is None:
                    t = motifs(v) if t is None else t
                    vus[z][nom] = k, cellule(t, nom)
                elif a[0] != k and z < 2:
                    animes.add(nom)
    for z, nom, o in cases:
        if nom not in vus[z]:
            vus[z][nom] = o, cellule({nom & 511: motifs(np.frombuffer(o + bytes(32 * 511), np.uint8))[0]}, nom)
    if cases:                       # cases connues du seul catalogue : animees si leur motif change pendant le releve
        base = np.frombuffer(vram, np.uint8)[:16384].reshape(512, 32)
        change = np.zeros(512, bool)
        for _, v, _, _ in images:
            change |= (np.frombuffer(v, np.uint8)[:16384].reshape(512, 32) != base).any(1)
        animes |= {nom for z, nom, _ in cases if z == 1 and change[nom & 511]}
    groupes, fiches = animations_rom(images, vus, anims) if anims else animations(images, vus, animes), []
    for z in (2, 0, 1):
        for nom, (_, c) in vus[z].items():
            o = octets((v_hud if z == 0 else v_ter)[c])
            if z == 2 and (nom in vus[0] or nom in vus[1]):
                continue
            if o not in stock:
                fiches.append(vus[z][nom][0] + bytes((nom >> 9 & 7 | (z == 0) << 7,)))
            i = stock.setdefault(o, len(stock))
            if z == 1 and nom in vus[0] and table[nom] != i & 255:
                conflits += 1
            table[nom] = i & 255
    entete = bytearray(18)
    entete[0] = len(stock) if groupes else 255
    cellules = list(stock)
    for j, (liste, contenus, _, bruts) in enumerate(groupes):
        entete[2 + 2 * j:4 + 2 * j] = bytes((len(cellules), len(liste)))
        for p, dessins in enumerate(contenus):
            for i, nom in enumerate(liste):
                if not p:
                    table[nom] = len(cellules)
                cellules.append(octets(v_ter[cellule({nom & 511: dessins[nom & 511]}, nom)]))
                fiches.append(bruts[p][nom & 511] + bytes((nom >> 9 & 7,)))
                if len(cellules) > 255:
                    sys.exit('plus de 255 cellules avec les tuiles animees')
        print(f'groupe anime {j} : {len(liste)} cellules, {len(contenus)} phases')
    animes -= {x for q in groupes for x in q[0]}
    if animes:
        print('attention : motifs animes, figes a leur premiere image :', len(animes))
    if conflits:
        print('attention : cellules communes au HUD et au terrain, couleurs du terrain retenues :', conflits)
    if len(stock) > 256:
        sys.exit(f'{len(stock)} cellules, 256 au plus')

    s = -int(regs[8]) & 255
    b = bytearray(b'\xff' * 0x4000)
    b[0:0x1000] = table
    b[0x1000:0x1700] = n.astype('<u2').tobytes()
    b[0x1700:0x1720] = b''.join(map(msx, pal))
    b[0x1720:0x1740] = b''.join(map(msx, pal_hud))
    b[0x1740:0x1748] = bytes((len(cellules) & 255, s, defile_y, int(v_ter[bord]), verrou | bool(regs[0] & 32) << 1, debut, 0, 0))
    b[0x1746:0x1758] = entete
    p = np.zeros(32)
    for _, v, c, g in memes[::max(1, len(memes) // 40)]:
        p += np.bincount(ecran_sms(v, g, 16 + (g[7] & 15)).ravel(), minlength=32) + pixels_sprites(v, g)
    b[0x1758:0x1778] = origine(v_ter, pal, cram, p) + origine(v_hud, pal_hud, cram, p)
    o = b''.join(cellules)
    b[0x1800:0x1800 + len(o)] = o
    open(sortie, 'wb').write(b)
    if sources:
        open(sources, 'wb').write(bytes(v_ter) + bytes(v_hud) + b''.join(fiches))

    if run:
        parcours(images, run, v_ter, v_hud, pal, pal_hud, verrou, suivi, [q[2] for q in groupes])
    if jeu:
        if poses:
            plans = jeu.convertir(place, DIST[np.ix_(pal, pal)])
            b = jeu.banques(plans)[0]
            open(poses, 'wb').write(b)
            print(f'{len(jeu.blocs)} poses, {len(plans)} plans, {len(b) // 16384} banques')
        if mobiles:
            import mobiles as mob
            if not jeu.__dict__.get('versions'):
                jeu.convertir(place, DIST[np.ix_(pal, pal)])
            choix = mob.choisir(jeu, images, premier, {x for q in groupes for x in q[0]})
            if choix:                                 # un seul moyen par partie : les immobiles sont alors des mobiles
                jeu.fixes = {}
            tete = ''
            if not choix:
                choix = mob.secours(jeu, images, premier)
                if choix:
                    jeu.fixes, tete = {}, 'secours\n'
            open(mobiles, 'w').write(tete + ''.join(' '.join(map(str, q)) + '\n' for q in choix))
        if fixes:
            open(fixes, 'wb').write(jeu.banque_fixes(place))
            for i, q in jeu.fixes.items():
                print(f'pose {i} immobile : {len(q)} exemplaires, {min(q)} a {max(q)} images, dessinee dans le decor')
        if index:
            open(index, 'w').write(''.join(f'{c} {i}\n' for c, i in jeu.cles) + ''.join(
                f'anim {j} {p} {x} {t.hex()}\n' for j, q in enumerate(groupes) for p, d in enumerate(q[3]) for x, t in d.items()))
    e = ecran_sms(vram, regs, bord)
    h = 16 if verrou else 0
    if reference:
        Image.fromarray(np.array([rgb(c) for c in range(64)], np.uint8)[cram[e]]).save(reference)
    lut = lambda p: np.array([rgb(c, [round(x * 255 / 7) for x in NIV]) for c in p], np.uint8)
    if prevision:
        p = np.concatenate([lut(pal_hud)[v_hud[e[:h]]], lut(pal)[v_ter[e[h:]]]])
        if regs[0] & 32:
            p[:, :8] = lut(pal)[v_ter[bord]]
        Image.fromarray(p).save(prevision)
    vus = cram[e]
    faux = np.concatenate([np.array(pal_hud)[v_hud[e[:h]]] != vus[:h], np.array(pal)[v_ter[e[h:]]] != vus[h:]])
    print(f'image {gf} : {len(cellules)} cellules, decalage {s},{defile_y}, HUD verrouille : {"oui" if verrou else "non"}, '
          f'{np.count_nonzero(terrain)} couleurs utiles -> 16')
    print('palette', ' '.join(f'{c:02X}' for c in pal), '| HUD', ' '.join(f'{c:02X}' for c in pal_hud[debut:debut + NSWAP]), 'en', debut)
    rem = sorted(((int((vus == c).sum()), c) for c in set(vus[faux].tolist())), reverse=True)
    print(f'pixels de teinte approchee : {100 * faux.mean():.1f} %', ' '.join(f'{c:02X}:{k}' for k, c in rem))


if __name__ == '__main__':
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument('dump')
    a.add_argument('image', type=int)
    a.add_argument('sortie')
    a.add_argument('--ref')
    a.add_argument('--prev')
    a.add_argument('--parcours')
    a.add_argument('--fin', type=int)
    a.add_argument('--objets')
    a.add_argument('--poses')
    a.add_argument('--fixes')
    a.add_argument('--mobiles')
    a.add_argument('--premier', type=lambda t: int(t, 0))
    a.add_argument('--catalogue')
    a.add_argument('--index')
    a.add_argument('--carte')
    a.add_argument('--nom')
    a.add_argument('--sources')
    a.add_argument('--animations')
    o = a.parse_args()
    if o.fixes and not o.objets:
        a.error('--fixes demande --objets')
    if o.objets and not (o.poses or o.carte) or o.poses and not o.objets:
        a.error('--objets va avec --poses ou --carte')
    if bool(o.carte) != bool(o.nom):
        a.error('--carte et --nom vont ensemble')
    c = json.load(open(o.carte)) if o.carte else None
    main(o.dump, o.image, o.sortie, o.ref, o.prev, o.parcours, o.fin, o.objets, o.poses, o.fixes, o.catalogue, o.index,
         c and (c['carte'], c['palettes'][o.nom]), o.sources, o.animations, o.mobiles, o.premier)
