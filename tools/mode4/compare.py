#!/usr/bin/env python3
"""Compare une capture openMSX (320 x 240, « screenshot -raw ») a la prevision de convert.py (256 x 192).

  compare.py CAPTURE.png PREVISION.png [--tolerance 0]

Cale l'image, puis compte les pixels dont la couleur differe. Code de sortie 1 au-dela de la tolerance (en pixels).
"""
import argparse
import sys
import numpy as np
from PIL import Image


def comparer(capture, prevision):
    c = np.array(Image.open(capture).convert('RGB')).astype(int)
    p = np.array(Image.open(prevision).convert('RGB')).astype(int)
    if c.shape != (240, 320, 3):
        sys.exit(f'capture de taille inattendue {c.shape[:2]} : utiliser screenshot -raw')
    best = None
    for y in range(0, 49):
        for x in range(0, 65):
            d = (np.abs(c[y:y + 192, x:x + 256] - p).max(-1) > 12)
            if best is None or d.sum() < best[0]:
                best = (int(d.sum()), x, y, d)
    return best


if __name__ == '__main__':
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument('capture')
    a.add_argument('prevision')
    a.add_argument('--tolerance', type=int, default=0)
    o = a.parse_args()
    n, x, y, d = comparer(o.capture, o.prevision)
    lignes = [int(i) for i in np.nonzero(d.any(1))[0]]
    col = np.nonzero(d.any(0))[0]
    print(f'{n} pixels differents sur 49152, image calee en {x},{y}' + (f', lignes {lignes[0]} a {lignes[-1]}, colonnes {col[0]} a {col[-1]}' if n else ''))
    sys.exit(n > o.tolerance)
