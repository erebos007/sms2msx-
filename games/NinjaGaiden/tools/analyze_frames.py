#!/usr/bin/env python3
"""Analyse de captures successives (une par image video) : defilement, dechirures, retours en arriere.
Usage : analyze_frames.py <dossier> '<motif>_f*.png' [fichier_images.txt]   (defaut : <dossier>/shot_walk_frames.txt)
Le numero d'image suit `_f` dans le nom des captures. Le fichier optionnel contient une ligne par image :
`<image> <R#2> <EPAGE> <ticks>` (journal ecrit par openmsx_replay.tcl) ; il sert a situer les bascules de page.
Pour chaque paire d'images consecutives, 8 bandes horizontales (sous le HUD) sont comparees : decalage horizontal dx
(-24..24 px) qui maximise la correspondance. Classes : fixe (dx = 0 partout), uniforme (meme dx non nul partout),
dechire (dx differents entre bandes), inconnu (correspondance < 0,8 dans une bande : contenu modifie hors decalage).
dx < 0 : le decor va vers la gauche (progression) ; dx > 0 : retour en arriere.
Pour les evenements inconnus ou dechires (6 premiers), une carte des differences (16 x 13 blocs) est imprimee apres
compensation du decalage dominant : '.' moins de 5 % de pixels differents, 'x' moins de 40 %, '#' 40 % ou plus."""
import glob, re, sys
import numpy as np
from PIL import Image

def load(p):
    im = np.asarray(Image.open(p).convert('L')).astype(np.int16)
    if im.shape[1] >= 512: im = im[::2, ::2]
    return im

def best_dx(a, b):
    best = (0, -1.0)
    for dx in range(-24, 25):
        m = (a[:, 24 + dx:232 + dx] == b[:, 24:232]).mean()
        if m > best[1] + 1e-9 or (abs(m - best[1]) <= 1e-9 and abs(dx) < abs(best[0])): best = (dx, m)
    return best

def diff_map(a, b, dx):
    h = a.shape[0]; out = []
    for by in range(13):
        y0, y1 = by * h // 13, (by + 1) * h // 13; row = ''
        for bx in range(16):
            x0 = 16 * bx
            xs = min(max(x0 + dx, 0), 256 - 16)
            fa = a[y0:y1, xs:xs + 16]; fb = b[y0:y1, x0:x0 + 16]
            r = (fa != fb).mean()
            row += '.' if r < 0.05 else ('x' if r < 0.4 else '#')
        out.append(row)
    return out

def main(d, pat, fr_file=None):
    files = sorted(glob.glob(d + '/' + pat), key=lambda p: int(re.search(r'_f(\d+)', p).group(1)))
    if len(files) < 2: print('moins de 2 images'); return
    fr = [load(p) for p in files]
    ids = [int(re.search(r'_f(\d+)', p).group(1)) for p in files]
    flips = set()
    if fr_file:
        try:
            prev = None
            for l in open(fr_file):
                t = l.split()
                if len(t) >= 2:
                    if prev is not None and t[1] != prev: flips.add(int(t[0]))
                    prev = t[1]
        except OSError: pass
    h = fr[0].shape[0]; y0, y1 = int(h * 0.18), int(h * 0.92); bh = (y1 - y0) // 8
    cnt = {'fixe': 0, 'uniforme': 0, 'dechire': 0, 'inconnu': 0}; back = fwd = 0; ev = []; maps = 0
    for k in range(1, len(fr)):
        res = [best_dx(fr[k][y0 + i * bh:y0 + (i + 1) * bh], fr[k - 1][y0 + i * bh:y0 + (i + 1) * bh]) for i in range(8)]
        dxs = [r[0] for r in res]; ms = [r[1] for r in res]
        if min(ms) < 0.8: c = 'inconnu'
        elif all(x == 0 for x in dxs): c = 'fixe'
        elif max(dxs) - min(dxs) <= 1: c = 'uniforme'
        else: c = 'dechire'
        cnt[c] += 1
        if c == 'uniforme':
            if sum(dxs) > 0: back += 1
            else: fwd += 1
        if c != 'fixe':
            near = [f for f in (ids[k] - 1, ids[k], ids[k] + 1) if f in flips]
            ev.append((ids[k], c, dxs, [round(float(m), 2) for m in ms], 'R2 change en %s' % near if near else 'sans bascule R2 proche'))
            if c in ('inconnu', 'dechire') and maps < 6:
                good = [x for x, m in zip(dxs, ms) if m > 0.9]
                dom = sorted(good)[len(good) // 2] if good else 0
                print('carte des differences, image', ids[k], 'decalage dominant', dom)
                for row in diff_map(fr[k], fr[k - 1], dom): print('  ' + row)
                maps += 1
    print('paires analysees :', len(fr) - 1, cnt, '| uniformes vers l avant :', fwd, '| en arriere :', back)
    print('images avec changement de R#2 :', sorted(flips)[:40], '(total %d)' % len(flips))
    for e in ev[:30]: print(e)

if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2], sys.argv[3] if len(sys.argv) > 3 else sys.argv[1] + '/shot_walk_frames.txt')
