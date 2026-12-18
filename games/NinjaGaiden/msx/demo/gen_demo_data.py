#!/usr/bin/env python3
"""Donnees de la demo moteur : decor foret (256x192, SCREEN 5) et planche de sprites (128x32),
tirees d'une capture openMSX x4 du stage 1 (1280x960, zone active x=54..1226, y=96..864).
Usage : python3 gen_demo_data.py capture.png  -> demo_bg.bin, demo_sheet.bin, demo_pal.bin
Les fichiers produits contiennent des graphismes du jeu : ne pas les commiter."""
import sys
from PIL import Image
im = Image.open(sys.argv[1]).convert('RGB'); px = im.load()
W, H = 256, 192
src = [[px[int(54 + (x + .5) * 1172 / 256), 96 + y * 4 + 2] for x in range(W)] for y in range(H)]
lv = {0: 0, 82: 1, 85: 1, 170: 2, 186: 2, 255: 3}
def q(c): return tuple(min(lv, key=lambda k: abs(k - v)) for v in c)
src = [[q(c) for c in r] for r in src]
# Ryu : boite 16x32 en (24,144) ; couleurs propres a Ryu
RX, RY = 24, 144
ryu_cols = {(186, 186, 255), (82, 82, 255), (255, 186, 82), (255, 255, 255)}
spr = [[src[RY + y][RX + x] if src[RY + y][RX + x] in ryu_cols else None for x in range(16)] for y in range(32)]
for y in range(RY, RY + 32):            # efface Ryu : recopie la zone 80 px plus a droite
    for x in range(RX, RX + 16):
        src[y][x] = src[y][x + 80]
cols = [(0, 0, 0)]
for r in src:
    for c in r:
        if c not in cols: cols.append(c)
enemy = {(186, 186, 255): (186, 82, 82), (82, 82, 255): (82, 0, 0)}
for c in list(enemy.values()):
    if c not in cols: cols.append(c)
for r in spr:
    for c in r:
        if c and c not in cols: cols.append(c)
assert len(cols) <= 16, len(cols)
idx = {c: i for i, c in enumerate(cols)}
def pack(rows): return bytes((rows[y][x] << 4) | rows[y][x + 1] for y in range(len(rows)) for x in range(0, len(rows[0]), 2))
# indice 0 = noir du decor ; transparence des sprites = 0 aussi (TIMP)
bg = [[idx[c] for c in r] for r in src]
def frame(mirror, bob, recol):
    out = [[0] * 16 for _ in range(32)]
    for y in range(32):
        for x in range(16):
            c = spr[y][15 - x if mirror else x]
            if c:
                c = recol.get(c, c) if recol else c
                yy = y + bob
                if yy < 32: out[yy][x] = idx[c]
    return out
sheet = [[0] * 128 for _ in range(32)]
k = 0
for recol in (None, enemy):
    for mirror in (False, True):
        for bob in (0, 1):
            f = frame(mirror, bob, recol)
            for y in range(32): sheet[y][16 * k:16 * k + 16] = f[y]
            k += 1
open('demo_bg.bin', 'wb').write(pack(bg))
open('demo_sheet.bin', 'wb').write(pack(sheet))
m = {0: 0, 1: 2, 2: 5, 3: 7}
pal = b''.join(bytes([(m[lv[r]] << 4) | m[lv[b]], m[lv[g]]]) for r, g, b in [tuple({0:0,1:82,2:186,3:255}[lv[v]] for v in c) for c in cols] + [(0, 0, 0)] * (16 - len(cols)))
open('demo_pal.bin', 'wb').write(pal)
Image.frombytes('RGB', (W, H), bytes(v for r in bg for i in r for v in cols[i])).resize((768, 576), Image.NEAREST).save('demo_bg_preview.png')
Image.frombytes('RGB', (128, 32), bytes(v for r in sheet for i in r for v in cols[i])).resize((512, 128), Image.NEAREST).save('demo_sheet_preview.png')
print(len(cols), 'couleurs')
