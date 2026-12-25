"""Rangement d'une cartouche : loger les donnees MSX dans les trous de la ROM SMS et des banques ajoutees.

Bibliotheque pour l'outil de chaque jeu ; exemple complet : games/NinjaGaiden/tools/foret.py.
Une ROM SMS contient ses tuiles de sprites ; le moteur affiche des poses deja converties et ne les lit plus : leur place
est libre. Rien n'est ecrase a l'aveugle : pose() verifie que les octets d'origine sont bien ceux attendus."""
import re
import sys

BANQUE = 0x4000


def catalogue(chemin):
    """Tuiles des cases et des poses d'un catalogue (format : convert.py)."""
    d, p, cases, poses = chemin.read_bytes(), 0, set(), set()
    while p < len(d):
        if d[p] < 3:
            cases.add(d[p + 3:p + 35])
            p += 35
        else:
            k = d[p + 9]
            p += 10 + 3 * k
            poses |= {d[p + 32 * i:p + 32 * i + 32] for i in range(k)}
            p += 32 * k
    return cases, poses


def trous(rom, cases, poses, debut=2 * BANQUE, taille=2048):
    """Zones de la ROM SMS qui ne contiennent que des tuiles de poses, jamais employees par le decor : (debut, fin)."""
    libre = bytearray(len(rom))
    for tuiles, v in ((poses, 1), (cases, 0)):
        for t in tuiles:
            o = rom.find(t)
            while o >= 0:
                libre[o:o + 32] = bytes((v,)) * 32
                o = rom.find(t, o + 1)
    r = []
    for b in range(debut, len(rom), BANQUE):
        for m in re.finditer(b'\1{%d,}' % taille, libre[b:b + BANQUE]):
            r.append((b + m.start(), b + m.end()))
    return r


class Place:
    """Trous de la cartouche : listes (banque, debut, fin), adresses dans la banque."""

    def __init__(self, libres):
        self.libres, self.poses = list(libres), []
        self.total = self.reste()

    def reste(self):
        return sum(c - b for _, b, c in self.libres)

    def placer(self, o, pas=1):
        """Met les octets dans le plus petit trou qui suffit, a une adresse multiple de pas. Rend banque et adresse vue en $8000."""
        q = [(c - b, n) for n, (_, b, c) in enumerate(self.libres) if c - (b + pas - 1 & -pas) >= len(o)]
        if not q:
            sys.exit(f'plus de place pour {len(o)} octets ; il reste {sorted(c - b for _, b, c in self.libres)[-5:]}')
        n = min(q)[1]
        b, a, c = self.libres[n]
        a = a + pas - 1 & -pas
        self.libres[n] = b, a + len(o), c
        self.poses.append((b, a, o))
        return b, 0x8000 + a


def pose(cartouche, banque, adresse, octets, origine=None):
    """Ecrit dans la cartouche. origine : ROM SMS decalee comme la cartouche ; sans elle, la place doit etre vide ($FF)."""
    a = banque * BANQUE + adresse
    if origine is not None:
        assert cartouche[a:a + len(octets)] == origine[a:a + len(octets)], hex(a)
    else:
        assert set(cartouche[a:a + len(octets)]) <= {255}, hex(a)
    cartouche[a:a + len(octets)] = octets


def symboles(carte):
    """Fichier .map de z88dk-z80asm -> dictionnaire."""
    r = {}
    for l in open(carte):
        m = re.match(r'^(\w+)\s*=\s*\$([0-9A-Fa-f]+)', l)
        if m:
            r[m[1]] = int(m[2], 16)
    return r
