#!/usr/bin/env python3
"""Image SMS calculee depuis la VRAM relevee par ref_sms.c : la reference des captures MSX.

  vue_sms.py PREFIXE PAS_VRAM PAS SORTIE.png [--sans-sprites]     (PAS multiple de PAS_VRAM)

La VRAM est celle de l'instant du pas : ce que la console montre pendant ce pas. Couleurs rendues comme sur le MSX (3 bits)."""
import sys
from pathlib import Path
import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parents[4] / 'tools/mode4'))
from convert import NIV, ecran_sms, motifs      # noqa: E402


def lire(prefixe, pas_vram, pas):
    with open(prefixe + '.vram', 'rb') as f:
        f.seek(pas // pas_vram * 16384)
        v = np.frombuffer(f.read(16384), np.uint8)
    with open(prefixe + '.nom', 'rb') as f:
        f.seek(pas * 1840 + 1792)
        d = f.read(48)
    return v, np.frombuffer(d[:32], np.uint8) & 63, np.frombuffer(d[32:], np.uint8)


def image(v, cram, regs, sprites=True):
    """Indices CRAM 0..31, 192 x 256."""
    e = ecran_sms(v, regs, 16 + (regs[7] & 15)).copy()
    if not regs[1] & 64:
        return np.full((192, 256), 16 + (regs[7] & 15))
    if not sprites:
        return e
    t, reste, pose = motifs(v), np.full(192, 8), np.zeros((192, 256), bool)
    base = 256 if regs[6] & 4 else 0
    for i in range(64):
        y = int(v[0x3F00 + i])
        if y == 0xD0:
            break
        x, n = int(v[0x3F80 + 2 * i]), int(v[0x3F81 + 2 * i])
        for k in range(8):
            l = (y + 1 + k) & 255
            if l < 192 and reste[l]:
                reste[l] -= 1
                q = t[base + n][k][:256 - x]
                m = (q > 0) & ~pose[l, x:x + 8]
                e[l, x:x + 8][m] = 16 + q[m]
                pose[l, x:x + 8] |= q > 0
    return e


def couleurs(e, cram):
    lut = np.array([[round(NIV[c >> s & 3] * 255 / 7) for s in (0, 2, 4)] for c in range(64)], np.uint8)
    return lut[cram[e]]


if __name__ == '__main__':
    v, c, r = lire(sys.argv[1], int(sys.argv[2]), int(sys.argv[3]))
    Image.fromarray(couleurs(image(v, c, r, '--sans-sprites' not in sys.argv), c)).save(sys.argv[4])
