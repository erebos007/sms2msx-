#!/usr/bin/env python3
"""Etapes Python de build-foret.sh.

  foret.py adapter SRC            remplace, dans les sources deja traitees par patch_sources.py, les routines d'affichage
  foret.py animations ROM.sms STAGE_ACTE SORTIE   dessins des tuiles animees, pour convert.py --animations
  foret.py tables ROM.sms INDEX.txt POSES.bin SORTIE  tables.inc et banques.inc
  foret.py lier FORET.map SRC     adresses de la liaison -> materiel.inc
  foret.py ranger BIN DONNEES SORTIE.rom"""
import re
import sys
from pathlib import Path

ID_PSG = 80                                     # rang dans la table sauts de foret.asm, x 4


def remplace(t, a, b, n=1):
    assert t.count(a) == n, f'{t.count(a)} fois : {a}'
    return t.replace(a, b)


def place_libre(t, n, fichier):
    """Met un fichier dans un trou de n octets laisse par patch_sources.py."""
    return remplace(t, f'    ds {n}\n', f'bo_trou{n}:\n    include "{fichier}"\n    ds bo_trou{n}+{n}-$\n')


def adapter(src):
    src = Path(src)
    for f in sorted(src.glob('banque*.asm')):
        t = f.read_text(encoding='utf8')
        t = re.sub(r'^    out \(PORT_PSG\),a[^\n]*', f'    rst $00                        ; MSX2 : son\n    db {ID_PSG}', t, flags=re.M)
        # DI protegeait l'acces au VDP SMS : ici il retarderait la fin du HUD et la musique
        i = t.index('IRQ_Vector:') + 40 if f.name == 'banque00.asm' else 0
        t = t[:i] + re.sub(r'^    di\b', '    nop', t[i:], flags=re.M)
        if f.name == 'banque00.asm':
            t = remplace(t, 'IRQ_Vector:\n    di\n    push af\n    push bc\n', 'IRQ_Vector:\n    jp msx_isr\n')
            t = remplace(t, 'VRAM_NameTable_Update:\n    ld hl,ram_C000', 'VRAM_NameTable_Update:\n    jp msx_pal')
            t, k = re.subn(r'(    or \(ix\+5\)\n    jr nz,loc_1A69\n    ld a,c\n)    call Object_Anim[^\n]*', r'\1    call msx_objet                 ; MSX2 : note l\'objet', t)
            assert k == 1
            # fond d'un trou : l'option invincible fait resauter le heros au lieu de l'y laisser
            t, k = re.subn(r'(    jr c,loc_367E\n)    ld a,\(ram_DFC4\)', r'\1    call msx_trou', t)
            assert k == 1, 'accroche des trous introuvable'
            # sub_14E2 ecrit les 22 rangees du decor : ici dans la table de noms en RAM ($E800), et previent le moteur
            t, k = re.subn(r'sub_14E2:\n.*?\n    ret\n', '''sub_14E2:
    ld a,(ram_C6C3)
    ld c,a
    ld hl,ram_C400
    ld de,$E880
msx_14E2:
    ld a,(hl)
    inc hl
    ld (de),a
    inc de
    cp c
    sbc a,a
    cpl
    and $10
    or $01
    ld (de),a
    inc de
    ld a,l
    cp $C0
    jr nz,msx_14E2
    bit 1,h
    jr z,msx_14E2
    ld ($EFC9),a
    ret
    nop
''', t, flags=re.S)
            assert k == 1
            # boucles sur la table d'objets : versions deroulees de msx/boucles.asm
            for motif, neuf in (
                    (r'(Objects_Scan:\n    ld c,\$00\n)    ld hl,ram_Objects[^\n]*\n    ld de,\$0020\n    ld b,\$28\n',
                     r'\1    call bo_objets\n    jp msx_1A5A\n    nop\n    nop\n'),
                    (r'(    djnz loc_1A3C\n)', r'\1msx_1A5A:\n'),
                    (r'loc_1A12:\n    ld a,\(hl\)\n    add a,c\n    ld \(hl\),a\n', 'loc_1A12:\n    jp bo_droite\n'),
                    (r'loc_1A24:\n    ld a,\(hl\)\n    sub c\n    ld \(hl\),a\n', 'loc_1A24:\n    jp bo_gauche\n'),
                    (r'loc_2E80:\n    exx\n    bit 0,\(iy\+0\)\n', 'loc_2E80:\n    jp bo_collisions5\n    nop\n    nop\n'),
                    (r'(    djnz loc_2E80\n)', r'\1msx_2E94:\n'),
                    (r'loc_2E9F:\n    exx\n    bit 0,\(iy\+0\)\n', 'loc_2E9F:\n    jp bo_collisions10\n    nop\n    nop\n'),
                    (r'(    djnz loc_2E9F\n)', r'\1msx_2EB0:\n'),
                    (r'loc_38BB:\n    call msx_names20[^\n]*\n', 'loc_38BB:\n    jp bo_cases\n'),
                    (r'(    djnz loc_3921\n)', r'\1msx_3928:\n'),
                    (r'sub_1A84:\n    ld hl,ram_C810\n', 'sub_1A84:\n    jp bo_boites\n'),
                    (r'sub_00C2:\n    ld hl,ram_C6DF\n', 'sub_00C2:\n    jp bo_compteurs\n')):
                t, k = re.subn(motif, neuf, t)
                assert k == 1, motif
            t = place_libre(t, 564, 'boucles_0.asm')
            t = place_libre(t, 89, 'boucles_1.asm')
            i = t.index('GameMode_Table:\n')            # la banque de chaque mode ; son adresse est dans scenes.asm
            j = t.index('loc_0EB3:', i)
            t = t[:i] + 'GameMode_Table:\n    db $0F,$C0,$BA\n' + ''.join(f'    db ${b:02X}\n    dw msx_mode\n' for b in (3, 4, 2, 15, 5, 3, 2, 3, 4, 3)) + t[j:]
            t = remplace(t, 'Gfx_LoadStream:\n    ld a,(ram_DFFF)\n', 'Gfx_LoadStream:\n    jp msx_flux\n')
            for r, n in ('VRAM_Copy', 7), ('VRAM_CopyDI', 13):      # une rangee a la fois ; meme longueur que l'original
                t, k = re.subn(rf'(\n{r}:\n    push bc\n).*?(    ld bc,\$0040\n)', r'\1    call msx_rangee\n' + '    nop\n' * n + ('    ei\n' if n > 7 else '') + r'\2', t, count=1, flags=re.S)
                assert k == 1, r
        if f.name == 'banque01.asm':
            t = remplace(t, 'sub_5313:\n    ld hl,ram_CCA5\n', 'sub_5313:\n    jp bo_apparitions\n')
            t, k = re.subn(r'    ds \$004E,\$00\n.*?dat_7D84:\n    ds \$007C,\$00\n.*?dat_7E00:\n    ds \$01F0,\$00\n',     # adresses video, pas des donnees
                           '    ds $000E,$00\ndefc dat_7D84 = $7D84\ndefc dat_7E00 = $7E00\n    include "boucles.asm"\n    ds $7FF0-$,$00\n', t, flags=re.S)
            assert k == 1
            t = remplace(t, 'sub_4D91:\n    ld ix,ram_CAC0\n', 'sub_4D91:\n    jp bo_armes\n    nop\n')
            t = remplace(t, 'sub_4CAE:\n    ld ix,ram_CA40\n', 'sub_4CAE:\n    jp bo_tirs\n    nop\n')
            t = remplace(t, '    djnz loc_4CB7\n', '    djnz loc_4CB7\nmsx_4CC2:\n')
        if f.name == 'banque02.asm':
            t = remplace(t, '    ld ix,ram_CB80\n    ld de,$0020\n    ld b,$09\n', '    jp bo_ennemis9\n    nop\n    ld de,$0020\n    ld b,$09\n')
            t = remplace(t, '    ld ix,ram_CB60\n    ld de,$0020\n    ld b,$0A\n', '    jp bo_ennemis10\n    nop\n    ld de,$0020\n    ld b,$0A\n')
            t, k = re.subn(r'b2_sub_9F1D:\n    nop\n    ld c,\$BF\n', 'b2_sub_9F1D:\n    jp bo_nom\n', t)
            assert k == 1, 'b2_sub_9F1D'
            t = remplace(t, 'b2_sub_9F31:\n    ld hl,ram_C818\n', 'b2_sub_9F31:\n    jp bo_armes_objet\n')
        if f.name == 'banque07.asm':                    # musique : chemin court, voir msx/son.asm
            t, k = re.subn(r'Sound_Update:\n    ld hl,ram_C108\n.*?(?=b7_sub_8069:)', 'Sound_Update:\n    include "son_maj.asm"\n    ds $69-$\n', t, flags=re.S)
            assert k == 1
# silence : l'original envoie dix octets par OTIR au port $7F
            t, k = re.subn(r'(b7_loc_8491:\n).*?(?=b7_dat_84A1:)', r'''\1    ld hl,b7_dat_84A1
    ld b,$0A
msx_silence:
    ld a,(hl)
    inc hl
    call sn76489
    djnz msx_silence
    jp b7_loc_81A6
    nop
''', t, flags=re.S)
            assert k == 1
            t = remplace(t, '    ds $036D,$FF', '    include "son.asm"\n    ds $4000-$,$FF             ; $ compte depuis le debut de la section')
        if f.name == 'banque15.asm':                    # region : PAL, sans mesurer la vitesse du processeur
            t = remplace(t, 'b15_loc_BB4E:\n    ld bc,$0A96\n    rst $00', 'b15_loc_BB4E:\n    ld a,$FF\n    jr b15_loc_BB68\n    rst $00')
            t = re.sub(r'(    jr b15_loc_BB68\n)    rst \$00[^\n]*\n    db \d+\n', r'\1    nop\n', t)
        f.write_text(t, encoding='utf8')


OCTETS = lambda b: ''.join('        defb ' + ','.join(map(str, b[i:i + 16])) + '\n' for i in range(0, len(b), 16))


B_POSES, TROU_MOTEUR, TROU_BOOT, TROU_SCENES = 18, 0x3400, 0x1400, 0x1200     # place laissee au moteur (banque 17), au demarrage et au menu (0), aux ecrans fixes (31)


def animations(rom, partie, sortie):
    """Dessins des tuiles animees de la partie (stage et acte, « 30 »), pour convert.py --animations."""
    rom, partie = open(rom, 'rb').read(), int(partie[0]) * 4 + int(partie[1])
    mot = lambda a: rom[a] | rom[a + 1] << 8
    d = mot(0x20BC + 2 * partie)                    # sub_1983, sub_1992, loc_0B18
    n, t1, t2, banque = rom[d], mot(d + 1), mot(d + 3), rom[d + 5]
    ecrits = {}                                     # tuile -> {etape: dessin}
    for i in range(n if n < 129 else 0):
        dest, source, k = (mot(t1 + 4 * i) & 0x3FFF) // 32, mot(t1 + 4 * i + 2), rom[mot(t2 + 2 * i)]
        s = banque * 0x4000 + (source & 0x3FFF)
        for j in range(k):
            ecrits.setdefault(dest + j, {})[i] = rom[s + 32 * j:s + 32 * j + 32]
    groupes = {}                                    # tuiles toujours ecrites aux memes etapes
    for x, e in ecrits.items():
        groupes.setdefault(tuple(e), []).append(x)
    with open(sortie, 'w') as f:
        for g, (etapes_g, tuiles) in enumerate(groupes.items()):
            phases = dict.fromkeys(tuple(ecrits[x][i] for x in tuiles) for i in etapes_g)
            for p, dessin in enumerate(phases):
                f.writelines(f'{g} {p} {x} {t.hex()}\n' for x, t in zip(tuiles, dessin))


def etapes(rom, partie, index):
    """Etapes de l'animation du decor : pour chacune, deux fois groupe et phase (255 = rien)."""
    mot = lambda a: rom[a] | rom[a + 1] << 8
    anim = {}
    for l in open(index):
        q = l.split()
        if q[0] == 'anim':
            anim.setdefault((int(q[1]), int(q[2])), {})[int(q[3])] = bytes.fromhex(q[4])
    d = mot(0x20BC + 2 * partie)                    # sub_1983, sub_1992, loc_0B18
    n, t1, t2, banque = rom[d], mot(d + 1), mot(d + 3), rom[d + 5]
    r, melees = [], 0
    for i in range(n):
        dest, source, k = mot(t1 + 4 * i) & 0x3FFF, mot(t1 + 4 * i + 2), rom[mot(t2 + 2 * i)]
        s = banque * 0x4000 + (source & 0x3FFF)
        charge = {dest // 32 + j: rom[s + 32 * j:s + 32 * j + 32] for j in range(k)}
        vus = {g for g, t in anim.items() if all(charge.get(x) == o for x, o in t.items())}
        vus = {(j, min(p for i, p in vus if i == j)) for j, _ in vus}
        melees += len(vus) > 2
        r += (sorted(vus) + [(255, 0)] * 2)[:2]
    if melees:
        print(f'partie {partie >> 2}-{partie & 3} : {melees} etapes touchent plus de deux groupes, deux suivis')
    assert n < 129
    return bytes((n,)) + bytes(x for e in r for x in e)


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


def trous(rom, cases, poses):
    """Zones de la ROM SMS qui ne contiennent que des motifs de sprites : l'affichage ne les lit plus."""
    libre = bytearray(len(rom))
    for tuiles, v in ((poses, 1), (cases, 0)):
        for t in tuiles:
            o = rom.find(t)
            while o >= 0:
                libre[o:o + 32] = bytes((v,)) * 32
                o = rom.find(t, o + 1)
    r = []
    for b in range(0x8000, len(rom), 0x4000):       # la banque 1 du jeu reste en page 1 : ne pas y toucher
        for m in re.finditer(b'\1{2048,}', libre[b:b + 0x4000]):
            r.append((b + m.start(), b + m.end()))
    return r


def tables(rom, donnees, sortie):
    """donnees : un dossier par partie, nomme stage et acte du jeu (02, 03, 11...), et commun, rempli par commun.py poses.
    Ecrit tables.inc, banques.inc, poses.bin, et donnees.txt : ce que ranger() pose dans les trous."""
    rom, sortie, donnees = open(rom, 'rb').read(), Path(sortie), Path(donnees)
    niv = (0, 2, 5, 7)
    couleurs = b''.join(bytes((niv[c & 3] << 4 | niv[c >> 4], niv[c >> 2 & 3])) for c in range(64))
    # Poses communes, et ou les trouver : le heros par numero, les autres par l'adresse de leur dessin
    commun = donnees / 'commun'
    poses = bytearray((commun / 'poses.bin').read_bytes())
    cles = {int(a): int(b) for a, b in (l.split() for l in open(commun / 'poses.idx'))}
    fin = lambda a, b: b - next((i for i in range(b - a) if poses[b - 1 - i] != 255), b - a)
    base = fin(0, 0x3FFF) + 255 & ~255
    ninja = [cles.get(0x10000 + i, 0) for i in range(256)]
    haut, listes = [0] * 256, bytearray()
    for h in range(256):
        q = [(c & 255, a) for c, a in cles.items() if c >> 8 == h]
        if q:
            haut[h] = 0x8000 + base + 0x400 + len(listes)
            listes += bytes((len(q),)) + b''.join(bytes((c, a & 255, a >> 8)) for c, a in q)
    t = b''.join(bytes(x & 255 for x in v) + bytes(x >> 8 for x in v) for v in (ninja, haut)) + listes
    assert base + len(t) <= 0x3FFF
    poses[base:base + len(t)] = t
    motifs = poses[0x3FFF]
    libres = [(B_POSES, base + len(t), 0x3FFF)]
    for b, p in ((motifs, 32), (len(poses) // 0x4000 - 1, 16)):
        libres.append((B_POSES + b, fin(b * 0x4000, b * 0x4000 + 0x4000) - b * 0x4000 + p - 1 & -p, 0x4000))
    (sortie / 'poses.bin').write_bytes(poses)
    suivante = B_POSES + len(poses) // 0x4000
    # Tuiles du decor, chacune une fois
    parties = [d for d in sorted(donnees.iterdir()) if (d / 'ps.bin').exists()]
    tuiles, cases, motifs_poses = {}, set(), set()
    for d in parties:
        q = (d / 'sources.bin').read_bytes()
        for i in range(64, len(q), 33):
            tuiles.setdefault(q[i:i + 32], len(tuiles))
        c, p = catalogue(d / 'cat.bin')
        cases |= c
        motifs_poses |= p
    assert len(tuiles) <= 2048, len(tuiles)
    for a, b in trous(rom, cases, motifs_poses):
        libres.append((1 + a // 0x4000, a % 0x4000, (b - 1) % 0x4000 + 1))
    libres += [(17, TROU_MOTEUR, 0x4000), (0, TROU_BOOT, 0x4000)] + [(b, TROU_SCENES if b == 31 else 0, 0x4000) for b in range(suivante, 32)]
    total, pose = sum(c - b for _, b, c in libres), []

    def placer(o, pas=1):
        """Le plus petit trou qui suffit."""
        q = [(c - b, n) for n, (_, b, c) in enumerate(libres) if c - (b + pas - 1 & -pas) >= len(o)]
        if not q:
            sys.exit(f'plus de place pour {len(o)} octets ; il reste {sorted(c - b for _, b, c in libres)[-5:]}')
        n = min(q)[1]
        b, a, c = libres[n]
        a = a + pas - 1 & -pas
        libres[n] = b, a + len(o), c
        pose.append((b, a, o))
        return b, 0x8000 + a
    octets = b''.join(tuiles)
    groupes = [placer(octets[i:i + 0x2000], 32) for i in range(0, len(octets), 0x2000)]
    fiches = {}
    for d in parties:
        p, ps, src = int(d.name[0]) * 4 + int(d.name[1]), (d / 'ps.bin').read_bytes(), (d / 'sources.bin').read_bytes()
        cel = [(tuiles[src[i:i + 32]], src[i + 32]) for i in range(64, len(src), 33)]
        assert len(cel) & 255 == ps[0x1740]
        noms = [(n, ps[n]) for n in range(4096) if ps[n]]
        fiches[p] = (ps[0x1700:0x1778] + src[:64] + etapes(rom, p, d / 'index.txt') + bytes((len(cel) & 255,))
                     + b''.join((n | (f & 7) << 11 | (f & 128) << 8).to_bytes(2, 'little') for n, f in cel)
                     + len(noms).to_bytes(2, 'little') + b''.join(n.to_bytes(2, 'little') + bytes((c,)) for n, c in noms)
                     + (commun / f'{d.name}.mob').read_bytes() + (commun / f'{d.name}.fix').read_bytes().rstrip(b'\xff'))
    adresses = [(0, 0)] * 32
    for p in sorted(fiches, key=lambda p: -len(fiches[p])):
        adresses[p] = placer(fiches[p])
    print(f'{len(tuiles)} tuiles de decor, {len(parties)} parties : {sum(map(len, fiches.values())) // 1024} Ko ; '
          f'libre {sum(c - b for _, b, c in libres) // 1024} Ko sur {total // 1024}')
    (sortie / 'donnees.txt').write_text(''.join(f'{b} {a} {o.hex()}\n' for b, a, o in pose))
    fiche = lambda q: OCTETS(b''.join(bytes((b, a & 255, a >> 8)) for b, a in q))
    (sortie / 'tables.inc').write_text('couleurs:\n' + OCTETS(couleurs) + 'parties:                        ; banque, adresse ; 0 = absente\n'
                                       + fiche(adresses) + 'm4til_banks:\n' + fiche(groupes))
    (sortie / 'banques.inc').write_text(f'defc pose_ninja = ${0x8000 + base:04X}\ndefc pose_haut = ${0x8200 + base:04X}\n')


def symboles(carte):
    r = {}
    for l in open(carte):
        m = re.match(r'^(\w+)\s*=\s*\$([0-9A-Fa-f]+)', l)
        if m:
            r[m[1]] = int(m[2], 16)
    return r


def lier(carte, src):
    s = symboles(carte)
    assert s['msx_bank_a'] == 0xE100 and s['msx_rst0'] == 0xE200
    with open(Path(src) / 'materiel.inc', 'a', encoding='utf8') as m:
        for n in 'msx_wfc msx_sat_upload msx_outi32 msx_names20 msx_vclear NOMS_NEUF ECRAN_NEUF msx_isr msx_pal msx_objet msx_trou msx_mode msx_flux msx_rangee msx_fin sn76489 SN_OCT SN_REG OBJ_N OBJ_NEUF BRUT'.split():
            m.write(f'{n} equ ${s[n]:04X}\n')


def ranger(bins, rom, sortie):
    b, rom = Path(bins), open(rom, 'rb').read()
    lire = lambda p: p.read_bytes()
    boot, liaison, moteur, menu, scenes = (lire(b / f'foret_{n}.bin') for n in ('BOOT', 'LIAISON', 'MOTEUR', 'MENU', 'SCENES'))
    assert len(boot) <= 0x100 and len(liaison) <= 0x800 and len(moteur) <= TROU_MOTEUR and 0x900 + len(menu) <= TROU_BOOT and len(scenes) <= TROU_SCENES, (
        len(boot), len(liaison), len(moteur), len(menu), len(scenes))
    sms = lire(b / 'fixe.bin')
    assert len(sms) == 0x8000
    for i in range(2, 16):
        q = lire(b / f'banque{i:02}.bin')
        assert len(q) == 0x4000, i
        sms += q
    r = ((boot.ljust(0x100, b'\xff') + liaison).ljust(0x900, b'\xff') + menu).ljust(0x4000, b'\xff') + sms + moteur.ljust(0x4000, b'\xff')
    r = bytearray((r + lire(b / 'poses.bin')).ljust(0x80000, b'\xff'))
    assert set(r[31 * 0x4000:31 * 0x4000 + TROU_SCENES]) == {255}
    r[31 * 0x4000:31 * 0x4000 + len(scenes)] = scenes
    for l in open(b / 'donnees.txt'):
        q, a, o = l.split()
        a, o = int(q) * 0x4000 + int(a), bytes.fromhex(o)
        if 0 < int(q) < 17:                         # trou de la ROM SMS : bien les octets attendus, pas du code deplace
            assert r[a:a + len(o)] == rom[a - 0x4000:a - 0x4000 + len(o)], hex(a)
        else:
            assert set(r[a:a + len(o)]) <= {255}, hex(a)
        r[a:a + len(o)] = o
    assert len(r) == 0x80000, len(r)
    print(f'liaison {len(liaison)} octets, moteur {len(moteur)}, ecrans fixes {len(scenes)}, cartouche {len(r) // 1024} Ko')
    open(sortie, 'wb').write(r)


globals()[sys.argv[1]](*sys.argv[2:])
