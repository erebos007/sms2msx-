#!/usr/bin/env python3
"""Faisabilite d'un rendu natif V9958 (MSX2+, SCREEN 5, sprites mode 2) a partir des sauvegardes de dump_state.tcl.
Fond : pixels 4 bits exacts (SCREEN 5) ; palette de 16 entrees (3 bits par composante) partagee par le fond et les sprites ; indicateurs de la table de noms (miroirs, priorite, palette).
Sprites : mode 2 = 1 couleur par ligne de sprite, 8 sprites par ligne, 32 sprites. Decomposition en plans de bits : l'indice de palette v (1 a 15) d'un pixel est la somme des plans
dont le bit est a 1 ; le plan k est un sprite de couleur 2^k avec CC=1 (sauf le plan de plus bas numero, CC=0) ; l'OR des couleurs reconstitue v (exact). Nombre de plans d'un sprite = longueur en bits de son indice maximal.
Usage : analyse_assets.py <dossier> -> rapport texte."""
import sys, glob, os
from collections import Counter

MSX3 = [0, 2, 5, 7]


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
    return (MSX3[c & 3], MSX3[(c >> 2) & 3], MSX3[(c >> 4) & 3])


def d2(a, b):
    return sum((x - y) ** 2 for x, y in zip(a, b))


def fit(counts, limit=16):
    cl = [[tuple(float(v) for v in c), w, [c]] for c, w in counts.items()]
    while len(cl) > limit:
        best = None
        for i in range(len(cl)):
            for j in range(i + 1, len(cl)):
                cost = cl[i][1] * cl[j][1] / (cl[i][1] + cl[j][1]) * d2(cl[i][0], cl[j][0])
                if best is None or cost < best[0]:
                    best = (cost, i, j)
        _, i, j = best
        a, b = cl[i], cl[j]
        w = a[1] + b[1]
        c = tuple((a[0][k] * a[1] + b[0][k] * b[1]) / w for k in range(3))
        cl[i] = [c, w, a[2] + b[2]]
        del cl[j]
    moved = 0
    tot = sum(counts.values())
    err = 0.0
    worst = 0.0
    for cc in cl:
        ent = tuple(int(round(v)) for v in cc[0])
        for m in cc[2]:
            if m != ent:
                dd = d2(m, ent) ** 0.5 * 255.0 / 7.0
                moved += counts[m]
                err += dd * counts[m]
                worst = max(worst, dd)
    return len(counts), moved, tot, (err / moved if moved else 0.0), worst


def analyse(path):
    d = load(path)
    out = []
    regs, raw, names, sat, cram = d['regs'], d['raw'], d['names'], d['sat'], d['cram']
    sx, sy = d['scroll'][0], d['scroll'][1]
    size16 = bool(regs[1] & 2)
    bank = 256 if regs[6] & 4 else 0
    out.append('regs R0=%02X R1=%02X R6=%02X R8(sx)=%d R9(sy)=%d ; sprites %s, banque de motifs de sprites %d' % (regs[0], regs[1], regs[6], sx, sy, '8x16' if size16 else '8x8', bank))
    counts = Counter()
    hf = vf = pr = pal = 0
    combos = set()
    tiles_seen = set()
    prio_rows = Counter()
    for i in range(768):
        lo, hi = names[2 * i], names[2 * i + 1]
        t = lo | ((hi & 1) << 8)
        if t >= 448:
            continue
        base = 16 if hi & 8 else 0
        hf += 1 if hi & 2 else 0
        vf += 1 if hi & 4 else 0
        pal += 1 if hi & 8 else 0
        if hi & 16:
            pr += 1
            prio_rows[i >> 5] += 1
        combos.add((t, hi & 0x1E))
        tiles_seen.add(t)
        for r in tile_rows(raw, t):
            for p in r:
                counts[rgb(cram[base + p])] += 1
    out.append('noms (rangees 0 a 23) : miroir horizontal %d cellules, miroir vertical %d, priorite sur les sprites %d (rangees %s), palette des sprites %d ; combinaisons (tuile, indicateurs) distinctes %d pour %d tuiles' % (hf, vf, pr, ','.join('%d:%d' % kv for kv in sorted(prio_rows.items())) or '-', pal, len(combos), len(tiles_seen)))
    bg_colors = len(counts)
    spr = []
    for i in range(64):
        y = sat[i]
        if y == 0xD0:
            break
        spr.append((y, sat[128 + 2 * i], sat[128 + 2 * i + 1]))
    vis = []
    sprc = Counter()
    for y, x, n in spr:
        h = 16 if size16 else 8
        top = y + 1
        if top > 191 and top < 256 - h:
            continue
        tiles = [(n & 0xFE) + bank, (n | 1) + bank] if size16 else [n + bank]
        if any(t >= 448 for t in tiles):
            continue
        rows = []
        for t in tiles:
            rows += tile_rows(raw, t)
        vis.append((top, h, rows))
        for r in rows:
            for p in r:
                if p:
                    sprc[rgb(cram[16 + p])] += 1
    allc = Counter(counts)
    for c, w in sprc.items():
        allc[c] += w * 4
    n, moved, tot, mean, worst = fit(allc)
    out.append('palette : fond %d couleurs RGB 3 bits, sprites %d, union %d ; ajustement a 16 entrees : %.2f %% des pixels modifies, erreur moyenne %.0f/255 sur ceux-la, maximum %.0f/255' % (bg_colors, len(sprc), n, 100.0 * moved / tot, mean, worst))
    order = [c for c, _ in sprc.most_common()]
    idx = {c: i + 1 for i, c in enumerate(order)}
    hist = Counter()
    lines = [0] * 256
    for top, h, rows in vis:
        m = 0
        for r in rows:
            for p in r:
                if p:
                    m = max(m, idx[rgb(cram[16 + p])])
        need = max(1, m.bit_length())
        hist[need] += 1
        for k in range(h):
            ly = (top + k) & 255
            if ly < 192:
                lines[ly] += need
    tp = sum(k * v for k, v in hist.items())
    out.append('sprites SMS visibles : %d ; couleurs de sprites %d ; sprites par nombre de plans (bits) : %s ; plans au total : %d (limite 32)' % (len(vis), len(sprc), ' '.join('%d:%d' % kv for kv in sorted(hist.items())), tp))
    out.append('sprites : si chaque sprite SMS devient un objet a part, plans maximum sur une ligne : %d (limite 8), lignes au-dessus de 8 : %d sur 192' % (max(lines[:192] or [0]), sum(1 for v in lines[:192] if v > 8)))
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
