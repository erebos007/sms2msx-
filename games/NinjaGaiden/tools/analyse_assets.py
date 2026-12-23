#!/usr/bin/env python3
"""Faisabilite d'un rendu natif V9938 (SCREEN 4, sprites mode 2) a partir des sauvegardes de dump_state.tcl.
Fond : par rangee de 8 pixels, le mode SCREEN 4 n'offre que 2 couleurs (premier plan / arriere-plan). Sprites : mode 2 = 1 couleur par ligne de sprite, 8 sprites par ligne,
32 sprites, les sprites superposes en mode OR permettent de combiner des couleurs. Usage : analyse_assets.py <dossier> -> rapport texte."""
import sys, glob, os
from collections import Counter


def load(path):
    d = {}
    for line in open(path):
        k, _, v = line.strip().partition(' ')
        if v:
            d[k] = bytes.fromhex(v)
    return d


def tile_rows(raw, t):
    x = (t & 31) * 8
    y = (t >> 5) * 8
    rows = []
    for r in range(8):
        o = (y + r) * 128 + x // 2
        px = []
        for v in raw[o:o + 4]:
            px += [v >> 4, v & 15]
        rows.append(px)
    return rows


def rgb(c):
    return ((c & 3), ((c >> 2) & 3), ((c >> 4) & 3))


def analyse(path):
    d = load(path)
    out = []
    regs, raw, names, sat, cram = d['regs'], d['raw'], d['names'], d['sat'], d['cram']
    sx, sy = d['scroll'][0], d['scroll'][1]
    size16 = bool(regs[1] & 2)
    bank = 256 if regs[6] & 4 else 0
    out.append('regs R0=%02X R1=%02X R2=%02X R6=%02X R8(sx)=%d R9(sy)=%d ; sprites %s, banque de motifs de sprites %d' % (regs[0], regs[1], regs[2], regs[6], sx, sy, '8x16' if size16 else '8x8', bank))
    bgcols = Counter()
    use = Counter()
    pal_sel = 0
    for i in range(768):
        lo, hi = names[2 * i], names[2 * i + 1]
        t = lo | ((hi & 1) << 8)
        if t < 448:
            use[t] += 1
        if hi & 8:
            pal_sel += 1
    rows_hist = Counter()
    tiles_ok = 0
    cells_ok = 0
    for t, n in use.items():
        worst = 0
        for r in tile_rows(raw, t):
            k = len(set(r))
            rows_hist[k] += n
            worst = max(worst, k)
        if worst <= 2:
            tiles_ok += 1
            cells_ok += n
    tot_rows = sum(rows_hist.values())
    out.append('fond (lignes 0 a 23 de la table de noms) : %d tuiles distinctes, %d cellules, %d cellules avec la palette des sprites' % (len(use), sum(use.values()), pal_sel))
    out.append('fond : rangees de 8 pixels par nombre de couleurs (ponderees par l usage) : ' + ' '.join('%d:%.1f%%' % (k, 100.0 * rows_hist[k] / tot_rows) for k in sorted(rows_hist)))
    out.append('fond : tuiles dont toutes les rangees ont au plus 2 couleurs : %d/%d (%.1f %%) ; cellules concernees %.1f %%' % (tiles_ok, len(use), 100.0 * tiles_ok / max(1, len(use)), 100.0 * cells_ok / max(1, sum(use.values()))))
    bgpal = set()
    sprpal = set()
    for i in range(768):
        lo, hi = names[2 * i], names[2 * i + 1]
        t = lo | ((hi & 1) << 8)
        if t >= 448:
            continue
        base = 16 if hi & 8 else 0
        for r in tile_rows(raw, t):
            for p in r:
                bgpal.add(rgb(cram[base + p]))
    spr = []
    for i in range(64):
        y = sat[i]
        if y == 0xD0:
            break
        x, n = sat[128 + 2 * i], sat[128 + 2 * i + 1]
        spr.append((y, x, n))
    row_hist = Counter()
    layers_total = 0
    lines = [0] * 256
    visible = 0
    for y, x, n in spr:
        h = 16 if size16 else 8
        top = y + 1
        if top > 191 and top < 256 - h:
            continue
        tiles = [(n & 0xFE) + bank, (n | 1) + bank] if size16 else [n + bank]
        if any(t >= 448 for t in tiles):
            continue
        visible += 1
        rows = []
        for t in tiles:
            rows += tile_rows(raw, t)
        need = 1
        for r in rows:
            cols = set(r) - {0}
            if cols:
                row_hist[len(cols)] += 1
                need = max(need, len(cols))
                for p in cols:
                    sprpal.add(rgb(cram[16 + p]))
        layers_total += need
        for k in range(h):
            ly = (top + k) & 255
            if ly < 192:
                lines[ly] += need
    tr = sum(row_hist.values())
    out.append('sprites SMS visibles : %d (sur %d dans la SAT) ; sprites V9938 necessaires en superposant un sprite par couleur : %d (limite 32)' % (visible, len(spr), layers_total))
    if tr:
        out.append('sprites : lignes non vides par nombre de couleurs (hors transparent) : ' + ' '.join('%d:%.1f%%' % (k, 100.0 * row_hist[k] / tr) for k in sorted(row_hist)))
    busy = [v for v in lines[:192] if v]
    over = sum(1 for v in lines[:192] if v > 8)
    out.append('sprites : maximum par ligne d ecran avec une couche par couleur : %d (limite 8), lignes au-dessus de 8 : %d sur 192' % (max(lines[:192] or [0]), over))
    allc = bgpal | sprpal
    out.append('couleurs RGB distinctes utilisees : fond %d, sprites %d, union %d (palette V9938 : 16 entrees dont la 0)' % (len(bgpal), len(sprpal), len(allc)))
    return out


def main(folder):
    for p in sorted(glob.glob(os.path.join(folder, '*.dump*'))):
        print('=== ' + os.path.basename(p))
        try:
            print('\n'.join(analyse(p)))
        except Exception as e:
            print('erreur : %r' % (e,))


if __name__ == '__main__':
    main(sys.argv[1] if len(sys.argv) > 1 else '.')
