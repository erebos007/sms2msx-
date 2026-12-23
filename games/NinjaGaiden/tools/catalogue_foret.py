#!/usr/bin/env python3
"""Catalogue de la foret (1-1) pour tools/mode4/convert.py --catalogue.

  catalogue_foret.py ROM.sms SORTIE.bin POSES.bin NOMS.bin [POSES.bin NOMS.bin ...]    une paire par acte

Heros : les 102 dessins viennent des tables de la ROM ($3CD5 : assemblage, $4397 : tuiles en banque 15). Cle = $10000 + numero ($CA29).
Autres objets et cases : releves en jouant des milliers de parties. Cle = adresse de l'assemblage (IX+6/7).
La sortie contient des graphismes du jeu : ne pas la publier."""
import struct
import sys

rom, sortie = open(sys.argv[1], 'rb').read(), sys.argv[2]
mot = lambda a: rom[a] | rom[a + 1] << 8
vues, cases, total = {}, {}, 0
for fp, fn in zip(sys.argv[3::2], sys.argv[4::2]):
    poses, noms, p = open(fp, 'rb').read(), open(fn, 'rb').read(), 0
    while p < len(poses):
        cle, n, k, v = struct.unpack_from('<4i', poses, p)
        p += 16
        parties, q = poses[p:p + 3 * k], p + 3 * k
        a = vues.get(cle)
        assert cle >= 0x10000 or not a or a[1:] == (parties, poses[q:q + 32 * k]), f'dessin {cle:04X} different selon l\'acte'
        vues[cle] = n + (a[0] if a else 0), parties, poses[q:q + 32 * k]      # premier dessin vu
        p = q + 32 * k * v
        total += n
    for q in range(0, len(noms), 35):
        cases.setdefault(noms[q:q + 3], noms[q + 3:q + 35])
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
for cle in [c for c in vues if 0xC000 <= c < 0x10000]:                      # assemblage fabrique en RAM (boss du 5-3) : dessin fini de la ROM
    n, parties, _ = vues[cle]
    fini = [v for c, v in vues.items() if c < 0xC000 and v[1][2::3] == parties[2::3]]
    if fini:
        vues[cle] = n, *fini[0][1:]
for cle, (n, parties, tuiles) in sorted(vues.items()):
    if cle < 0x10000:
        b += struct.pack('<BIIB', 3, cle, max(1, int(n * ech)), len(parties) // 3) + parties + tuiles
for c, t in cases.items():
    b += bytes((c[0] + 1,)) + c[1:] + t
open(sortie, 'wb').write(b)
print(f'heros : {heros} dessins, dont {ajout} jamais vus en jouant ; autres : {sum(c < 0x10000 for c in vues)} ; cases : {len(cases)}')
