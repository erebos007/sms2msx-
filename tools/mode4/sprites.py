"""Objets SMS -> sprites V9958 (mode 2, 16 x 16, plans combines par OU). Utilise par convert.py --objets.

Un objet = une pose posee en (y, x). Une pose = des tuiles SMS de 8 x 8, telles que le jeu les compose.
Fichier d'objets, une fiche par image du releve, dans le meme ordre :
  u32 image, u8 n, puis n fois : i16 y, i16 x (coordonnees ecran), u8 p, puis p fois : i8 dy, i8 dx, u8 tuile

Banque des poses, vue en $8000 :
  mots : adresse de chaque pose
  pose : version complete, puis version reduite a 2 plans par bloc ; l'octet d'avant est son numero d'objet fixe
  version : nombre de blocs, puis par bloc : dy, dx, nombre de plans, numero du premier plan (u16)
Banque des objets fixes (--fixes), vue en $8000, 15 poses au plus :
  nombre de poses, nombre de lignes, puis par pose : pose, largeur, hauteur, dx, dy, x et y du dessin, x du masque
  $8080 : lignes de 128 octets a poser en page 1, a partir de la ligne 144, tassees (voir tasser)
  $BFFF de la banque des poses : nombre de banques de motifs
Banques des motifs : 32 octets par plan. Banques des couleurs, a la suite : 16 octets par plan.
"""
import collections
import itertools
import struct
import numpy as np

COMB = [c for k in (1, 2, 3, 4) for c in itertools.combinations(range(16), k)]


def fermeture(codes):
    """Couleurs obtenues par OU d'une partie non vide des codes -> masque de bits."""
    v = {0} if 0 in codes else set()
    for c in codes:
        v |= {a | c for a in v} | {c}
    return sum(1 << a for a in v)


FERM = [fermeture(c) for c in COMB]
PAR_K = {k: np.array(sorted({f for c, f in zip(COMB, FERM) if len(c) == k})) for k in (1, 2, 3)}


def lire(chemin):
    d, p, images = open(chemin, 'rb').read(), 0, {}
    while p < len(d):
        f, n = struct.unpack_from('<IB', d, p)
        p += 5
        objets = []
        for _ in range(n):
            y, x, k = struct.unpack_from('<hhB', d, p)
            p += 5
            objets.append((y, x, tuple(struct.unpack_from('<bbB', d, p + 3 * i) for i in range(k))))
            p += 3 * k
        images[f] = objets
    return images


def dessin(parties, tuiles):
    """Pose -> dy, dx, image en indices 0..15, -1 = transparent. La premiere partie est au-dessus."""
    y0, x0 = min(p[0] for p in parties), min(p[1] for p in parties)
    h, l = max(p[0] for p in parties) + 8 - y0, max(p[1] for p in parties) + 8 - x0
    m = np.full((h, l), -1)
    for (dy, dx, _), t in reversed(list(zip(parties, tuiles))):
        b = np.unpackbits(np.frombuffer(t, np.uint8).reshape(8, 4)[..., None], axis=-1)
        c = b[:, 0].astype(int) | b[:, 1] << 1 | b[:, 2] << 2 | b[:, 3] << 3
        z = m[dy - y0:dy - y0 + 8, dx - x0:dx - x0 + 8]
        z[c > 0] = c[c > 0]
    return y0, x0, m


def decouper(m):
    """Fenetres de 16 x 16 couvrant le dessin ; le moins possible."""
    h, l = m.shape
    grand = np.full((h + 32, l + 32), -1)
    grand[16:16 + h, 16:16 + l] = m
    best = None
    for oy in range(16):
        b = []
        for y in range(16 - oy, 16 + h, 16):
            x = -99
            for c in np.nonzero((grand[y:y + 16] >= 0).any(0))[0]:
                if c >= x + 16:
                    x = int(c)
                    b.append((y - 16, x - 16, grand[y:y + 16, x:x + 16].copy()))
        b = [q if q[2].shape == (16, 16) else (q[0], q[1], np.pad(q[2], ((0, 16 - q[2].shape[0]), (0, 16 - q[2].shape[1])),
             constant_values=-1)) for q in b]
        if best is None or len(b) < len(best):
            best = b
    return best


def immobiles(images, suivi, duree=50):
    """Poses qui ne bougent jamais par rapport au decor, et restent au moins `duree` images en moyenne."""
    pistes, vives, x, y, avant = collections.defaultdict(list), {}, 0, 0, None
    for (_, _, _, g), objets in zip(images, suivi):
        if avant is not None:
            x += (int(avant[8]) - int(g[8]) + 128 & 255) - 128
            y += (int(g[9]) - int(avant[9]) + 112) % 224 - 112
        avant, neuves = g, {}
        for oy, ox, i in objets:
            k = i, ox + x, oy + y
            if k in neuves:
                continue
            neuves[k] = vives.get(k) or [0]
            if k not in vives:
                pistes[i].append(neuves[k])
            neuves[k][0] += 1
        vives = neuves
    return {i: [n for n, in p] for i, p in sorted(pistes.items()) if sum(n for n, in p) >= duree * len(p)}


class Poses:
    def __init__(self, images, objets, groupe, en_plus=(), seules=False):
        """images : releves (image, vram, cram, registres) ; groupe : indice SMS 0..15 -> couleur retenue 0..15 ;
        en_plus : poses absentes du releve (cle, poids, parties, tuiles) ; seules : ne garder qu'elles."""
        self.num, self.suivi, self.blocs, self.dessins = {}, [], [], []
        usage = collections.Counter()
        if seules:
            for _, _, parties, tuiles in en_plus:
                self.num.setdefault((parties, tuiles), len(self.num))
        for f, v, _, g in images:
            if g[1] & 3:
                raise SystemExit('sprites 8 x 16 ou agrandis : non gere')
            base, liste = 0x2000 if g[6] & 4 else 0, []
            for y, x, parties in objets.get(f, ()):
                k = parties, tuple(v[base + 32 * t:base + 32 * t + 32].tobytes() for _, _, t in parties)
                if seules and k not in self.num:
                    continue
                i = self.num.setdefault(k, len(self.num))
                usage[i] += 1
                liste.append((y, x, i))
            self.suivi.append(liste)
        self.cles = []
        for cle, poids, parties, tuiles in en_plus:
            i = self.num.setdefault((parties, tuiles), len(self.num))
            usage[i] += poids
            self.cles.append((cle, i))
        self.fixes = immobiles(images, self.suivi)
        for parties, tuiles in self.num:
            y0, x0, m = dessin(parties, tuiles)
            m = np.where(m >= 0, groupe[m], -1)
            self.dessins.append((y0, x0, m))
            self.blocs.append([(y0 + y, x0 + x, b) for y, x, b in decouper(m)])
        # ensembles de couleurs par ligne, pour l'ordre de la palette
        ens, self.poids = {}, []
        for i, bl in enumerate(self.blocs):
            for _, _, b in bl:
                s = {frozenset(r[r >= 0].tolist()) for r in b} - {frozenset()}
                self.poids.append((usage[i] / (50 if i in self.fixes else 1), [ens.setdefault(e, len(ens)) for e in s]))
        self.ens, self.memo = list(ens), {}

    def besoin(self, masque):
        if masque not in self.memo:
            self.memo[masque] = next((k for k in (1, 2, 3) if (masque & ~PAR_K[k] == 0).any()), 4)
        return self.memo[masque]

    def ordre(self, penalite, tours=3000):
        """Place des 16 couleurs demandant le moins de plans. penalite(ordre) : cout ajoute, en plans."""
        def cout(p):
            n = [self.besoin(sum(1 << p[c] for c in e)) for e in self.ens]
            return sum(u * max(n[i] for i in q) for u, q in self.poids if q) + penalite(p)
        best = None
        for graine in range(2):
            rng, p = np.random.default_rng(graine), list(range(16))
            c = cout(p)
            for i in range(tours):
                a, b = rng.choice(16, 2, replace=False)
                p[a], p[b] = p[b], p[a]
                n = cout(p)
                if n <= c or rng.random() < np.exp((c - n) / (c * .01 * (1 - i / tours) + 1e-9)):
                    c = n
                    if best is None or c < best[0]:
                        best = c, p[:]
                else:
                    p[a], p[b] = p[b], p[a]
        return best[1]

    def convertir(self, place, dist):
        """Decoupe en plans. place : couleur -> entree de palette ; dist : ecart entre deux entrees."""
        plans, connus, self.versions = [], {}, []
        for bl in self.blocs:
            v = []
            for limite in (4, 2):
                w = []
                for y, x, b in bl:
                    m = np.where(b >= 0, np.array(place)[b], -1)
                    p = self.plans(m, limite, dist)
                    cle = b''.join(p)
                    if cle not in connus:
                        connus[cle] = len(plans)
                        plans += p
                    w.append((y, x, len(p), connus[cle]))
                v.append(w)
            self.versions.append(v)
        return plans

    @staticmethod
    def plans(m, limite, dist):
        choix = []
        for r in m:
            v = [int(c) for c in r if c >= 0]
            if not v:
                choix.append(())
                continue
            u, n = np.unique(v, return_counts=True)
            masque, best = sum(1 << int(c) for c in u), None
            for c, f in zip(COMB, FERM):
                if len(c) > limite:
                    break
                if masque & ~f == 0:
                    best = 0, c
                    break
            if best is None:
                for c, f in zip(COMB, FERM):
                    if len(c) > limite:
                        break
                    s = [i for i in range(16) if f >> i & 1]
                    e = float((dist[np.ix_(u, s)].min(1) * n).sum())
                    if best is None or e < best[0]:
                        best = e, c
            choix.append(best[1])
        k = max(1, max(map(len, choix)))
        motif, coul = np.zeros((k, 16, 16), np.uint8), np.zeros((k, 16), np.uint8)
        for y, (r, c) in enumerate(zip(m, choix)):
            if not c:
                continue
            obtenu = {}
            for t in range(1, 1 << len(c)):
                o = 0
                for i in range(len(c)):
                    o |= c[i] if t >> i & 1 else 0
                obtenu.setdefault(o, t)
            for i, e in enumerate(c):
                coul[i, y] = e
            for x, p in enumerate(r):
                if p >= 0:
                    t = obtenu[min(obtenu, key=lambda o: dist[p, o])]
                    for i in range(len(c)):
                        motif[i, y, x] = t >> i & 1
        coul[1:] |= 0x40                    # CC : combine par OU avec les plans precedents
        res = []
        for i in range(k):
            o = np.packbits(motif[i], axis=1)
            res.append(o[:, 0].tobytes() + o[:, 1].tobytes() + coul[i].tobytes() + bytes(16))
        return res

    def banque_fixes(self, place):
        """Dessins et masques des poses immobiles, ranges de gauche a droite puis de haut en bas."""
        page, table, x, y, haut = np.zeros((112, 256), np.uint8), [], 0, 0, 0
        for i in self.fixes:
            y0, x0, m = self.dessins[i]
            h, l = m.shape
            if h > 32 or l > 32 or len(table) == 15:
                print(f'pose {i} : trop grande ou trop nombreuse pour le decor, reste en sprite')
                continue
            if x + 2 * l > 256:
                x, y, haut = 0, y + haut, 0
            if y + h > 112:
                print(f'pose {i} : plus de place, reste en sprite')
                continue
            page[y:y + h, x:x + l] = np.where(m >= 0, np.array(place)[m], 0)
            page[y:y + h, x + l:x + 2 * l] = np.where(m >= 0, 0, 15)
            table.append(struct.pack('<BBBbbBBB', i, l, h, x0, y0, x, 144 + y, x + l))
            x, haut = x + 2 * l, max(haut, h)
        n = y + haut
        b = bytes((len(table), n)) + b''.join(table)
        b = b.ljust(0x80, b'\0') + tasser((page[:n, 0::2] << 4 | page[:n, 1::2]).tobytes())
        return b.ljust(0x4000, b'\xff')

    def banques(self, plans, fixes=None):
        """fixes : pose -> son numero parmi les objets fixes ; par defaut, son propre numero (256 poses au plus).
        Rend les banques, et l'adresse de la fiche de chaque pose."""
        n, d, corps, adresses = len(self.versions), bytearray(), bytearray(), []
        for i, v in enumerate(self.versions):
            corps.append(fixes.get(i, 0) if fixes is not None else i & 255)
            adresses.append(0x8000 + 2 * n + len(corps))
            d += adresses[-1].to_bytes(2, 'little')
            for w in v:
                corps.append(len(w))
                for y, x, k, i in w:
                    corps += struct.pack('<bbBH', y, x, k, i)
        d += corps
        if len(d) > 0x3FFF:
            raise SystemExit(f'fiches des poses : {len(d)} octets, 16383 au plus')
        motifs, couleurs = b''.join(p[:32] for p in plans), b''.join(p[32:48] for p in plans)
        k = -(-len(motifs) // 0x4000)
        return (d.ljust(0x3FFF, b'\xff') + bytes((k,)) + motifs.ljust(k * 0x4000, b'\xff')
                + couleurs.ljust(-(-len(couleurs) // 0x4000) * 0x4000, b'\xff')), adresses


def tasser(d):
    """Compression par repetitions : n < 128, n + 1 octets tels quels ; n > 128, l'octet suivant 257 - n fois."""
    r, i, brut = bytearray(), 0, bytearray()

    def vider():
        if brut:
            r.append(len(brut) - 1)
            r.extend(brut)
            brut.clear()
    while i < len(d):
        n = 1
        while i + n < len(d) and n < 128 and d[i + n] == d[i]:
            n += 1
        if n > 2:
            vider()
            r += bytes((257 - n, d[i]))
            i += n
        else:
            brut.append(d[i])
            i += 1
            if len(brut) == 128:
                vider()
    vider()
    return bytes(r)
