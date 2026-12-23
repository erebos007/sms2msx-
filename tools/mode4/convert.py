#!/usr/bin/env python3
"""Decor SMS mode 4 -> banque de 16 Ko pour src/backend/msx2plus/mode4_bg.inc (MSX2+, SCREEN 5).

  convert.py ECRAN.dump IMAGE SORTIE.bin [--ref REFERENCE.png] [--prev PREVISION.png] [--parcours RUN.bin [--fin N]]

ECRAN.dump vient de screen_dump.c ; IMAGE est le numero d'un de ses releves. Les autres releves de meme palette
servent a choisir les 16 couleurs. REFERENCE = decor vu sur SMS, PREVISION = decor attendu sur MSX (256 x 192).
Les sorties contiennent des graphismes du jeu : ne pas les publier.

Banque, vue en $8000 :
  $8000  4096 o  nom SMS sur 12 bits -> numero de cellule
  $9000  1792 o  table de noms
  $9700    32 o  palette du terrain (R et B, puis G)
  $9720    32 o  palette du HUD verrouille : seules les entrees 1 a 4 different
  $9740     5 o  nombre de cellules (0 = 256), camera X (- registre 8), decalage Y (registre 9), couleur du bord,
                 drapeaux (bit 0 = HUD verrouille, bit 1 = 8 pixels de gauche masques)
  $9800          cellules 8 x 8, 4 bits par pixel, 32 octets chacune, 256 au plus

--parcours : les images IMAGE a N se suivent (PAS = 1 dans screen_dump). SORTIE contient alors les cellules de tout le
parcours, et RUN.bin le defilement a rejouer par tests/msx2plus/replay.asm :
  $8000     1 o  nombre de palettes ; $8002 : adresse du premier pas
  $8040    64 o  par palette : terrain, puis HUD
  puis, par image : drapeaux (bit 0 = colonne, bit 1 = palette, bit 7 = fin), camera X, [palette], [colonne, 22 noms]

Non gere : colonnes de droite verrouillees (bit 7 du registre 0), registres changes en cours d'image, priorite du
decor sur les sprites.
"""
import argparse
import sys
import numpy as np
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


def parcours(images, sortie, v_ter, v_hud, pal, pal_hud, verrou):
    """Ecrit le defilement : une colonne au plus par image, rangees 2 a 23."""
    p_ter, p_hud = np.zeros(32), np.zeros(32)
    for _, v, _, g in images[::max(1, len(images) // 40)]:
        e = ecran_sms(v, g, 16 + (g[7] & 15))
        h = 16 if verrou else 0
        p_hud += np.bincount(e[:h].ravel(), minlength=32)
        p_ter += np.bincount(e[h:].ravel(), minlength=32)
    palettes, flux, avant, colonnes = {}, bytearray(), None, 0
    for f, v, c, g in images:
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
            flux += bytes((d, -int(g[8]) & 255)) + fin
        avant = n, k
    flux += b'\x80\0'
    if len(palettes) > 8:
        sys.exit(f'{len(palettes)} palettes, 8 au plus')
    b = bytearray(0x40)
    b[0], b[2:4] = len(palettes), (0x8040 + 64 * len(palettes)).to_bytes(2, 'little')
    b += b''.join(p for _, p in palettes.values()) + flux
    if len(b) > 0x4000:
        sys.exit(f'parcours de {len(b)} octets, 16384 au plus : reduire --fin')
    open(sortie, 'wb').write(b.ljust(0x4000, b'\xff'))
    print(f'parcours : {len(images)} images, {colonnes} colonnes, {len(palettes)} palettes, {len(b)} octets')


def main(dump, tick, sortie, reference=None, prevision=None, run=None, fin=None):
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

    # HUD : NSWAP entrees remplacees, celles dont le HUD a le moins besoin
    cout = lambda s: float((DIST[:, s].min(1) * hud).sum())
    pal_hud, places = list(pal), []
    for _ in range(NSWAP if verrou else 0):
        essais = [(cout(pal_hud[:i] + [c] + pal_hud[i + 1:]), i, c) for i in range(16) if i not in places and pal[i] != 0
                  for c in range(64) if hud[c]]
        _, i, c = min(essais)
        pal_hud[i] = c
        places.append(i)
    # ordre final : 0 = noir, 1..NSWAP = entrees echangees, puis le reste
    ordre = [pal.index(0)] + places + [i for i in range(16) if i != pal.index(0) and i not in places]
    pal, pal_hud = [pal[i] for i in ordre], [pal_hud[i] for i in ordre]

    vers = lambda p: DIST[:, p].argmin(1)[cram].astype(np.uint8)   # indice CRAM -> entree MSX
    v_ter, v_hud = vers(pal), vers(pal_hud)

    # Stock : cellules distinctes apres conversion. Le terrain passe apres le HUD, et l'emporte en cas de conflit.
    images = [r for r in tous if r[0] >= tick and (fin is None or r[0] <= fin)] if run else choix
    if run and [r[0] for r in images] != list(range(tick, tick + len(images))):
        sys.exit('images non consecutives : relever avec PAS = 1')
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
    for z in (2, 0, 1):
        for nom, (_, c) in vus[z].items():
            q = (v_hud if z == 0 else v_ter)[c]
            o = (q[:, 0::2] << 4 | q[:, 1::2]).tobytes()
            if z == 2 and (nom in vus[0] or nom in vus[1]):
                continue
            i = stock.setdefault(o, len(stock))
            if z == 1 and nom in vus[0] and table[nom] != i & 255:
                conflits += 1
            table[nom] = i & 255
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
    b[0x1740:0x1748] = bytes((len(stock) & 255, s, defile_y, int(v_ter[bord]), verrou | bool(regs[0] & 32) << 1, 0, 0, 0))
    o = b''.join(stock)
    b[0x1800:0x1800 + len(o)] = o
    open(sortie, 'wb').write(b)

    if run:
        parcours(images, run, v_ter, v_hud, pal, pal_hud, verrou)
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
    print(f'image {gf} : {len(stock)} cellules, decalage {s},{defile_y}, HUD verrouille : {"oui" if verrou else "non"}, '
          f'{np.count_nonzero(terrain)} couleurs utiles -> 16')
    print('palette', ' '.join(f'{c:02X}' for c in pal), '| HUD', ' '.join(f'{c:02X}' for c in pal_hud[1:NSWAP + 1]))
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
    o = a.parse_args()
    main(o.dump, o.image, o.sortie, o.ref, o.prev, o.parcours, o.fin)
