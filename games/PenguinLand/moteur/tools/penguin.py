#!/usr/bin/env python3
"""Penguin Land -> src/backend/msx2plus : adaptation des sources SMS privees, conversion des dessins, rangement de la cartouche.

  penguin.py convertir ROM.sms RELEVES SORTIE     dessins et couleurs (numpy et PIL) ; RELEVES : voir releves.sh
  penguin.py adapter SRC                          remplace les acces au materiel dans une copie des sources
  penguin.py tables DONNEES SORTIE                tables.inc et poses.bin
  penguin.py lier PENGUIN.map SRC                 donne aux sources du jeu les adresses de la liaison
  penguin.py ranger BINS CARTOUCHE.rom

Appele par build.sh, sauf convertir. Aucune adresse du jeu ne bouge : chaque remplacement garde sa longueur."""
import json
import pickle
import re
import struct
import subprocess
import sys
from pathlib import Path

OUTILS = Path(__file__).resolve().parents[4] / 'tools/mode4'
sys.path.insert(0, str(OUTILS))
B_POSES, B_IMMO, B_IMAGES, BANQUES = 12, 18, 22, 32
PINGOUIN, OEUF = 0x1454, 0x1845             # dessins dont le jeu change les motifs
BONUS = (0x433E, 0x4357, 0x4372, 0x4381, 0x438A, 0x4393, 0x439C)       # dessins rares, que les releves peuvent manquer
LOGOS = Path(__file__).resolve().parents[2] / 'assets/title_logos.json'
CREDITS = 'MSX2 PORT', 'EREBOS007 & CODEX 2026'     # ecran de credits de la version native
PASSANTS = (0x379A, 0x37A7, 0x37B4, 0x37C9, 0x37D6, 0x37E3)            # les trois pingouins d'une manche gagnee : motifs a part
VARIABLES = {0: 0x15, 10: 0x04, 16: 0x10}   # couleurs propres a chaque manche : ici des couleurs que rien d'autre n'emploie



# ---------------------------------------------------------------- code du jeu
def bloc(t, nom, avant, apres, n=1):
    """Remplace n fois, apres l'etiquette nom (ou partout si None), les instructions avant par apres. « ; » les separe."""
    motif = r'\n'.join(r'[ \t]*' + re.escape(i.strip()) + r'[ \t]*(?:;[^\n]*)?' for i in avant.split(';')) + r'(?=\n)'
    debut = t.index(f'\n{nom}:') + len(nom) + 2 if nom else 0
    r, k = re.subn(motif, lambda m: '\n'.join('    ' + i.strip() for i in apres.split(';')), t[debut:], count=n)
    assert k == n, f'{nom} : {k} fois « {avant} »'
    return t[:debut] + r


def adapter(src):
    from acces_vdp import REGLES, SON, fm_directe, remplace
    from boucles import adresses, boucles
    src = Path(src)
    m = src / 'materiel.inc'
    t, k = re.subn(r'(MAPPER_SLOT2\s+equ )\$FFFF', r'\1$DFFF', m.read_text(encoding='utf8'))
    assert k == 1
    m.write_text(t, encoding='utf8')
    z, u = ((src / f'banque0{i}.asm').read_text(encoding='utf8').replace('\r', '') for i in (0, 1))
    nop = lambda n: '; nop' * n
    # Demarrage, interruption, attentes d'image
    z = bloc(z, 'Reset', 'di; ld sp,$C0FF; im 1; jr Init', 'jp msx_rst0' + nop(5))
    z = bloc(z, 'IRQ_Vector', 'jp IRQ_Handler', 'jp msx_isr')
    z = bloc(z, 'IRQ_Exit', 'call Sound_Update', 'ret' + nop(2))
    z = bloc(z, 'MainLoop_WaitVBlank', 'ei; ld a,(ram_VBlankWait); or a; jp nz,MainLoop_WaitVBlank', 'call msx_pas' + nop(5))
    u = bloc(u, 'loc_48F6', 'ld a,(ram_VBlankWait); or a; jr nz,loc_48F6', 'call msx_pas' + nop(3))
    # Console export ; pas de RAM de sauvegarde : toujours le chemin « cartouche neuve », sans ecrire en $8000-$BFFF
    z = bloc(z, 'DetectRegion', 'ld a,$01; ld (ram_IsJapan),a', 'xor a; ld (ram_IsJapan),a; ret')
    u = bloc(u, 'SRAM_Load', 'jp nz,loc_4066', 'jp loc_4066')
    u = bloc(u, 'loc_406C', 'ld (hl),a', 'nop')
    u = bloc(u, 'loc_406C', 'ld ($9C20),a', 'nop' + nop(2))
    u = bloc(u, 'loc_406C', 'ld ($9C10),hl', 'nop' + nop(2))
    for e in ('SRAM_SaveUnlocked', 'SRAM_SaveRound', 'SRAM_LoadRound'):
        u = bloc(u, e, 'ld a,$08', 'ret; nop')
    u = re.sub(r'(?m)^ +ld \(MAPPER_CTRL\),a.*$', '    nop\n    nop\n    nop', u)
    # Puce FM : trouvee au demarrage par fm_cherche ; ensuite le pilote de son lui ecrit directement
    z = bloc(z, 'loc_01C2', 'and $01; out (PORT_FM_CTRL),a; ld (ram_FMPresent),a', 'ld a,($FFE6); nop; ld (ram_FMPresent),a')
    u, k = fm_directe(u)
    assert k == 33, k
    # D'un ecran a l'autre
    for t, e in ((z, 'Restart'), (z, 'State_Title'), (z, 'State_NewGame'), (z, 'RoundIntro_Run'), (z, 'Editor_Run'),
                 (z, 'Editor_Save'), (z, 'Editor_Load')):
        z = bloc(z, e, 'ld bc,$8001; call VDP_SetReg', 'call msx_scene' + nop(3))
    z = bloc(z, 'Round_Setup', 'ld bc,$8001; call VDP_SetReg', 'call msx_manche' + nop(3))
    u = bloc(u, 'State_Boot', 'ld bc,$8001; call VDP_SetReg', 'call msx_scene' + nop(3))
    u = bloc(u, 'Ending_Sequence', 'call DisplayOff', 'call msx_scene')
    # Ecran de credits, puis la suite de la fin
    a, b = u.split('\nEnding_Sequence:')
    u = a + '\nEnding_Sequence:' + bloc(b, 'loc_479F', 'ld b,$80; call WaitFrames; call DisplayOff', 'ld b,$80; call WaitFrames; call msx_credit')
    # Oeuf perdu, partout ou le jeu le decide : msx_perdu, qui l'ignore avec le code du titre. Abandon et temps : inchanges
    son = 'ld a,$80; ld (ram_GameState),a; ld a,$90; ld (ram_SoundRequest),a; ret'
    for e, suite in (('Egg_Fall', 'loc_165A'), ('Egg_Broken', 'loc_16FF')):
        z = bloc(z, e, son, f'call msx_perdu; jr nc,{suite}; ld a,$90; ld (ram_SoundRequest),a; ret')
    for e in ('loc_088A', 'loc_1A78', 'loc_26DE', 'loc_2923', 'CameelBrick_Update'):
        z = bloc(z, e, 'ld a,$80; ld (ram_GameState),a', 'call msx_perdu; nop; nop')
    z = bloc(z, 'loc_10C9', 'ld a,$80; ld (ram_GameState),a; ret', 'call msx_perdu; ret c; nop; nop')
    # Copies vers la VRAM, table des sprites
    z = bloc(z, 'VRAM_Copy', 'ld a,e; out (PORT_VDP_CTRL),a', 'jp msx_copie')
    z = bloc(z, 'VRAM_FillWords', 'ld a,e; out (PORT_VDP_CTRL),a', 'jp msx_remplit')
    z = bloc(z, 'VRAM_ReadByte', 'ld a,e; out (PORT_VDP_CTRL),a', 'jp msx_lit')
    z = bloc(z, 'VRAM_Write4', 'ld a,e; out (PORT_VDP_CTRL),a', 'jp msx_ecrit4')
    # table des sprites : le moteur la lit dans la RAM du jeu
    z = bloc(z, 'SAT_Upload', 'ld c,$BE; ld hl,ram_SpriteY', 'ret' + nop(4))
    # Personnages et tuiles animees
    # Boucles les plus lentes, reecrites : meme RAM a la sortie
    z = boucles(z, (Path(__file__).resolve().parents[1] / 'msx/boucles.inc').read_text(encoding='utf8'),
                adresses(src.parent / 'orig/fixe.map'))
    z = bloc(z, 'Gfx_FrameUpdates', 'call VRAM_Copy', 'call msx_oeuf')
    z = bloc(z, 'loc_0878', 'call VRAM_Copy', 'call msx_pingouin')
    z = bloc(z, 'BgAnim_Upload', 'ld a,e; out (PORT_VDP_CTRL),a', 'jp msx_anime')
    n = 0
    for i, t in ((0, z), (1, u)):
        t = re.sub(r'(?m)^ +ld \(MAPPER_SLOT2\),a.*$', '    call msx_bank_a', t)
        t, k = remplace(t, REGLES + [SON])
        n += k
        (src / f'banque0{i}.asm').write_text(t, encoding='utf8', newline='\n')
    print(n, 'acces au materiel remplaces')


# ---------------------------------------------------------------- dessins
def catalogue(rom, cas, obj):
    """Tout ce qu'une manche peut montrer, au format de convert.py --catalogue."""
    tuile = lambda t: rom[0x14E20 + 32 * (t - 16):0x14E20 + 32 * (t - 15)]     # motifs $10 a $DB, fixes
    cases, dessins, p = {0: bytes(32)}, set(BONUS), 0
    for i in range(0, len(cas), 34):
        n = cas[i] | cas[i + 1] << 8
        if n and not 0x140 <= n < 0x144:               # 0 : seulement dans deux rangees jamais montrees
            assert cases.setdefault(n, cas[i + 2:i + 34]) == cas[i + 2:i + 34]
    for i in range(4):
        cases[0x140 + i] = rom[0x14B20 + 32 * i:0x14B40 + 32 * i]
    # Manche gagnee, jamais dans les releves : panneau BONUS (cadre, points, temps), prises dans la ROM
    panneau = [rom[a] | rom[a + 1] << 8 for a in range(0x18000, 0x18000 + 5 * 44, 2)]
    panneau += [0x100 | t for t in (*range(0x44, 0x4E), *rom[0x3946:0x394B])]
    for n in panneau:
        t = n & 511
        assert 0x100 <= t < 0x1BE, hex(n)
        q = rom[(0x14000 if t < 0x159 else 0x167A0 - 0x59 * 32) + 32 * (t - 0x100):][:32]
        if n and not 0x140 <= n < 0x144:
            assert cases.setdefault(n, q) == q, hex(n)
    while p < len(obj):
        ds, k = struct.unpack_from('<5xH4xB', obj, p)
        dessins.add(ds)
        p += 13 + 32 * k
    r = b''.join(struct.pack('<BH', 2, n) + t for n, t in sorted(cases.items()))

    def pose(cle, d, contenu):
        q = rom[d + 1:d + 1 + 3 * rom[d]]
        t = b''.join(contenu(q[i]) for i in range(2, len(q), 3))
        assert len(t) == 32 * rom[d]
        return struct.pack('<BIIB', 3, cle, 100, rom[d]) + q + t
    # Le pingouin et l'oeuf : un numero par contenu, comme msx_pingouin et msx_oeuf (penguin.asm)
    ping = {i: 0xC000 + 256 * i for i in range(40)} | {40 + i: 0x8000 + 256 * i for i in range(40)} | {254: 0x1D370, 255: 0x1E310}
    oeuf = {i: 0xE800 + 128 * i for i in range(8)} | {254: 0x1D470, 255: 0x1E410}
    vu = lambda a: any(rom[a:a + 128])
    for i, a in ping.items():
        if vu(a):
            r += pose(0x10000 + i, PINGOUIN, lambda t: rom[a + 32 * (t - 4):a + 32 * (t - 3)])
    for i, a in oeuf.items():
        if vu(a):
            r += pose(0x200 + i, OEUF, lambda t: rom[a + 32 * (t - 12):a + 32 * (t - 11)])
    for d in PASSANTS:
        r += pose(d, d, lambda t: rom[0x17440 + 32 * (t - 0x40):][:32])
    for d in sorted(dessins - {PINGOUIN, OEUF, *PASSANTS}):
        r += pose(d, d, tuile)
    return r


def calques(rom):
    """Ce que la version MSX ajoute aux ecrans du jeu, pour ecrans.py : logos du titre, credits de la fin."""
    c = lambda a: [x & 63 for x in rom[a:a + 16]]
    r = [{'fond': c(0x492), 'x': q['x'], 'y': q['y'], 'lignes': q['rows']} for q in json.loads(LOGOS.read_text())]
    fin = c(0xEC00)
    noir, lignes = f'{fin.index(0):X}', []
    marques = {'&': (0, 24, 36, 24, 42, 36, 26, 0)}
    for t in CREDITS:
        g = []                                          # lettres du jeu, a chasse variable
        for l in t:
            if l == ' ':
                g.append(['.' * 3] * 8)
                continue
            n = 17 + ord(l) - 65 if l.isalpha() else ord(l) - 47
            d = marques.get(l) or [rom[0x6363 + 32 * n + 4 * y] & ~(rom[0x6364 + 32 * n + 4 * y] | rom[0x6365 + 32 * n + 4 * y]
                                                                | rom[0x6366 + 32 * n + 4 * y]) for y in range(8)]
            b = [f'{o:08b}' for o in d]
            x = [i for i in range(8) if any(o[i] == '1' for o in b)]
            g.append([''.join(noir if o[i] == '1' else '.' for i in range(x[0], x[-1] + 1)) + '.' for o in b])
        lignes.append([''.join(q[y] for q in g) for y in range(8)])
    n = max(len(l[0]) for l in lignes)
    n += n & 1
    centre = lambda s: s.rjust((n + len(s) + 1) // 2, '.').ljust(n, '.')
    lignes = [centre(s) for l in lignes for s in l + ['']][:-1]
    r.append({'fond': fin, 'x': 128 - n // 2, 'y': 175, 'lignes': lignes, 'nom': 'credit'})
    return r


def lire_pas(prefixe):
    """Un releve de ref_sms : pas, table des noms, palette, registres, RAM, et VRAM quand elle est la."""
    nom, ram, vram = (Path(f'{prefixe}.{e}').read_bytes() for e in ('nom', 'ram', 'vram'))
    pas = len(nom) // 1840
    pv = -(-pas // (len(vram) // 16384))
    for i in range(0, pas, pv):
        n = nom[1840 * i:1840 * i + 1840]
        v = vram[16384 * (i // pv):16384 * (i // pv + 1)]
        yield i, v[:0x3800] + n[:0x700] + v[0x3F00:], n[1792:1824], n[1824:], ram[8192 * i:8192 * i + 8192]


def convertir(rom, releves, sortie):
    rom, releves, sortie = Path(rom).read_bytes(), Path(releves), Path(sortie)
    sortie.mkdir(parents=True, exist_ok=True)
    py = lambda f, *a: subprocess.run([sys.executable, str(OUTILS / f), *map(str, a)], check=True)
    (sortie / 'cat.bin').write_bytes(catalogue(rom, (releves / 'tout.cas').read_bytes(), (releves / 'tout.obj').read_bytes()))
    with open(sortie / 'niveau.dump', 'wb') as f:
        for i, v, c, g, r in lire_pas(releves / 'niveau'):
            if g[1] & 0x40 and r[0x110] & 0x21:
                c = bytearray(c)
                for k, x in VARIABLES.items():
                    c[k] = x
                premier = i if not f.tell() else premier
                f.write(struct.pack('<I', i) + v + c + g)
                dernier = v, c, g
        # Une image de plus, avec toutes les cases du jeu : le releve d'une seule manche n'a pas toutes les couleurs
        v, c, g = map(bytearray, dernier)
        d, noms = (sortie / 'cat.bin').read_bytes(), b''
        for p in range(0, len(d), 35):
            if d[p] != 2:
                break
            n = d[p + 1] | d[p + 2] << 8
            v[32 * (n & 511):32 * (n & 511) + 32] = d[p + 3:p + 35]
            noms += d[p + 1:p + 3]
        v[0x3800:0x3F00] = (noms * 0x700)[:0x700]
        g[9] = 0
        f.write(struct.pack('<I', 0xFFFFFF) + v + c + g)
    (sortie / 'anim.txt').write_text(''.join(f'0 {p} {0x140 + i} {rom[0x14B20 + 128 * p + 32 * i:0x14B40 + 128 * p + 32 * i].hex()}\n'
                                             for p in range(6) for i in range(4)))
    py('commun.py', 'carte', sortie / 'carte.json', f'n={sortie / "niveau.dump"};{premier};{sortie / "cat.bin"}',
       '--exactes', ','.join(map(str, range(1, 15))), '--secondes', 5)
    # 15 couleurs utiles : une est donc en double. Les personnages prennent la premiere des deux, l'autre va au bord
    q = json.loads((sortie / 'carte.json').read_text())
    p = q['palettes']['n']
    q['carte'] = [p.index(p[e]) if i else 0 for i, e in enumerate(q['carte'])]
    bord = next(e for e in range(1, 16) if p[e] in p[:e])
    assert len(set(p)) == 15 and bord not in q['carte'] and 0 not in q['carte'][1:], (p, q['carte'])
    (sortie / 'carte.json').write_text(json.dumps(q))
    py('convert.py', sortie / 'niveau.dump', premier, sortie / 'decor.bin', '--carte', sortie / 'carte.json', '--nom', 'n',
       '--catalogue', sortie / 'cat.bin', '--animations', sortie / 'anim.txt', '--ref', sortie / 'ref.png', '--prev', sortie / 'prev.png')
    b = bytearray((sortie / 'decor.bin').read_bytes())
    # Le bord (CRAM 16) : l'entree rendue libre plus haut
    b[0x1758 + bord] = b[0x1768 + bord] = 16
    b[0x1743] = bord
    print('couleurs SMS des 16 entrees :', list(b[0x1758:0x1768]))
    (sortie / 'decor.bin').write_bytes(b)
    (sortie / 'index.txt').write_text('')
    (sortie / 'fixes.bin').write_bytes(bytes(2))
    py('commun.py', 'poses', sortie, sortie / 'carte.json', f'n={sortie}', '--immobiles')
    # Ecrans fixes
    captures = []
    for f in sorted(releves.glob('ecran*.nom')):
        images, avant = [], None
        for i, v, c, g, r in lire_pas(f.with_suffix('')):
            e = (v, c, g)
            if r[0x110] & 0x21 and not r[0x111]:
                g = bytes(16)                            # la manche n'est pas un ecran fixe : comme un ecran eteint
            if e != avant:
                images.append((i, v, c, g, bytes(0xC0) + c + c))
                avant = e
        n = sortie / (f.stem + '.pkl')
        pickle.dump(images, open(n, 'wb'))
        captures.append(n)
    (sortie / 'calques.json').write_text(json.dumps(calques(rom)))
    py('ecrans.py', '--copies', '--images', sortie / 'images.bin', '--calques', sortie / 'calques.json', sortie / 'scenes.inc', *captures)


# ---------------------------------------------------------------- cartouche
def tables(donnees, sortie):
    donnees, sortie = Path(donnees), Path(sortie)
    niv = (0, 2, 5, 7)
    couleurs = b''.join(bytes((niv[c & 3] << 4 | niv[c >> 4], niv[c >> 2 & 3])) for c in range(64))
    poses = bytearray((donnees / 'poses.bin').read_bytes())
    cles = {int(a): int(b) for a, b in (l.split() for l in open(donnees / 'poses.idx'))}
    fin = max(i for i in range(0x3FFF) if poses[i] != 255) + 1
    base = fin + 255 & ~255
    heros = [cles.get(0x10000 + i, 0) for i in range(256)]
    haut, listes = [0] * 256, bytearray()
    for h in range(256):
        q = [(c & 255, a) for c, a in cles.items() if c >> 8 == h]
        if q:
            haut[h] = 0x8400 + base + len(listes)
            listes += bytes((len(q),)) + b''.join(bytes((c, a & 255, a >> 8)) for c, a in q)
    t = b''.join(bytes(x & 255 for x in v) + bytes(x >> 8 for x in v) for v in (heros, haut)) + listes
    assert base + len(t) <= 0x3FFF, 'index des dessins trop grand'
    poses[base:base + len(t)] = t
    (sortie / 'poses.bin').write_bytes(poses)
    octets = ''.join('        defb ' + ','.join(map(str, couleurs[i:i + 16])) + '\n' for i in range(0, 128, 16))
    (sortie / 'tables.inc').write_text(f'couleurs:\n{octets}defc pose_ninja = ${0x8000 + base:04X}\ndefc pose_haut = ${0x8200 + base:04X}\n')


def lier(carte, src):
    s = {q[0]: int(q[2].lstrip('$'), 16) for q in map(str.split, open(carte)) if len(q) > 2 and q[1] == '='}
    assert s['msx_bank_a'] == 0xE100 and s['msx_rst0'] == 0xE200
    with open(Path(src) / 'materiel.inc', 'a', encoding='utf8') as m:
        m.write('\n' + ''.join(f'{n} equ ${a:04X}\n' for n, a in sorted(s.items()) if n.startswith('msx_')))


def ranger(bins, sortie):
    lire = lambda n: (Path(bins) / n).read_bytes()
    boot, liaison, moteur, scenes = (lire(f'penguin_{n}.bin') for n in ('BOOT', 'LIAISON', 'MOTEUR', 'SCENES'))
    assert len(boot) <= 0x200 and len(liaison) <= 0x800 and len(moteur) <= 0x4000 and len(scenes) <= 0x4000, (
        len(boot), len(liaison), len(moteur), len(scenes))
    sms = lire('fixe.bin') + b''.join(lire(f'banque0{i}.bin') for i in range(2, 8))
    assert len(sms) == 0x20000 and sms[0x1F0:0x1F3] == b'\x3a\x5b\xc1'
    r = (boot.ljust(0x200, b'\xff') + liaison).ljust(0x4000, b'\xff') + sms
    r += b''.join(x.ljust(0x4000, b'\xff') for x in (moteur, scenes, lire('decor.bin'))) + lire('poses.bin')
    assert len(r) == B_IMMO * 0x4000, f'B_IMMO = {len(r) // 0x4000} dans penguin.asm et ici'
    r += lire('immo.bin')
    assert len(r) == B_IMAGES * 0x4000, f'B_IMAGES = {len(r) // 0x4000} dans penguin.asm et ici'
    r += lire('images.bin')
    assert len(r) <= BANQUES * 0x4000, len(r) / 0x4000
    Path(sortie).write_bytes(r.ljust(BANQUES * 0x4000, b'\xff'))
    print(f'liaison {len(liaison)} octets, moteur {len(moteur)}, ecrans fixes {len(scenes)}, '
          f'banques occupees {-(-len(r) // 0x4000)} sur {BANQUES}')


if __name__ == '__main__':
    if len(sys.argv) < 3 or sys.argv[1] not in ('convertir', 'adapter', 'tables', 'lier', 'ranger'):
        sys.exit(__doc__)
    globals()[sys.argv[1]](*sys.argv[2:])
