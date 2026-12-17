#!/usr/bin/env python3
"""Analyse de captures successives (une par image video) : defilement, dechirures, retours en arriere.
Usage : analyze_frames.py <dossier> '<motif>_f*.png'   (le numero d'image suit `_f` dans le nom)
Pour chaque paire d'images consecutives, 8 bandes horizontales (sous le HUD) sont comparees : decalage horizontal dx
(-24..24 px) qui maximise la correspondance. Classes : fixe (dx = 0 partout), uniforme (meme dx non nul partout),
dechire (dx differents entre bandes), inconnu (correspondance < 0,8 : changement de scene ou sprite). dx < 0 : le decor va
vers la gauche (progression) ; dx > 0 : retour en arriere."""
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

def main(d, pat):
    files = sorted(glob.glob(d + '/' + pat), key=lambda p: int(re.search(r'_f(\d+)', p).group(1)))
    if len(files) < 2: print('moins de 2 images'); return
    fr = [load(p) for p in files]
    ids = [int(re.search(r'_f(\d+)', p).group(1)) for p in files]
    h = fr[0].shape[0]; y0, y1 = int(h * 0.18), int(h * 0.92); bh = (y1 - y0) // 8
    cnt = {'fixe': 0, 'uniforme': 0, 'dechire': 0, 'inconnu': 0}; back = fwd = 0; ev = []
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
        if c != 'fixe': ev.append((ids[k], c, dxs, [round(float(m), 2) for m in ms]))
    print('paires analysees :', len(fr) - 1, cnt, '| uniformes vers l avant :', fwd, '| en arriere :', back)
    for e in ev[:25]: print(e)

if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
