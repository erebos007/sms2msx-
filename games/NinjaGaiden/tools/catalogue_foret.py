#!/usr/bin/env python3
"""Catalogue de la foret (1-1) pour tools/mode4/convert.py --catalogue.

  catalogue_foret.py ROM.sms POSES.bin NOMS.bin SORTIE.bin

Heros : les 102 dessins viennent des tables de la ROM ($3CD5 : assemblage, $4397 : tuiles en banque 15). Cle = $10000 + numero ($CA29).
Autres objets et cases : releves en jouant des milliers de parties. Cle = adresse de l'assemblage (IX+6/7).
La sortie contient des graphismes du jeu : ne pas la publier."""
import struct
import sys

rom, poses, noms, sortie = (open(p, 'rb').read() if i < 3 else p for i, p in enumerate(sys.argv[1:5]))
mot = lambda a: rom[a] | rom[a + 1] << 8
vues, p, total = {}, 0, 0
while p < len(poses):
    cle, n, k, v = struct.unpack_from('<4i', poses, p)
    p += 16
    parties, q = poses[p:p + 3 * k], p + 3 * k
    vues[cle] = n, parties, poses[q:q + 32 * k]      # premier dessin vu
    p = q + 32 * k * v
    total += n
heros = (min(mot(0x3CD5 + 2 * i) for i in range(90)) - 0x3CD5) // 2
ech, b, ajout = 1500 * 8 / total, bytearray(), 0
for i in range(heros):
    a, l = mot(0x3CD5 + 2 * i), mot(0x4397 + 2 * i)
    k = rom[a]
    parties = rom[a + 1:a + 1 + 3 * k]
    t = [mot(l + 1 + 2 * j) for j in range(rom[l])]
    n = vues.get(0x10000 + i, (0,))[0]
    ajout += not n
    b += struct.pack('<BIIB', 3, 0x10000 + i, max(1, int(n * ech)), k) + parties
    for j in range(k):
        s = 15 * 0x4000 + (t[parties[3 * j + 2]] & 0x3FFF)
        b += rom[s:s + 32]
for cle, (n, parties, tuiles) in sorted(vues.items()):
    if cle < 0x10000:
        b += struct.pack('<BIIB', 3, cle, max(1, int(n * ech)), len(parties) // 3) + parties + tuiles
for q in range(0, len(noms), 35):
    b += bytes((noms[q] + 1,)) + noms[q + 1:q + 35]
open(sortie, 'wb').write(b)
print(f'heros : {heros} dessins, dont {ajout} jamais vus en jouant ; autres : {sum(c < 0x10000 for c in vues)} ; cases : {len(noms) // 35}')
