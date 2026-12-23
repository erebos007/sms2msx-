#!/usr/bin/env python3
"""Etapes Python de build-foret.sh.

  foret.py adapter SRC            remplace, dans les sources deja traitees par patch_sources.py, les routines d'affichage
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
            i = t.index('GameMode_Table:\n')            # 1 : une partie ; 2 a 8 : la suite ; 9, 10 : le menu
            j = t.index('loc_0EB3:', i)
            t = t[:i] + 'GameMode_Table:\n    db $0F,$C0,$BA\n' + ''.join(f'    db $02\n    dw msx_{m}\n' for m in ['partie'] + ['suite'] * 7 + ['fin', 'fin']) + t[j:]
        if f.name == 'banque15.asm':                    # region : PAL, sans mesurer la vitesse du processeur
            t = remplace(t, 'b15_loc_BB4E:\n    ld bc,$0A96\n    rst $00', 'b15_loc_BB4E:\n    ld a,$FF\n    jr b15_loc_BB68\n    rst $00')
            t = re.sub(r'(    jr b15_loc_BB68\n)    rst \$00[^\n]*\n    db \d+\n', r'\1    nop\n', t)
        f.write_text(t, encoding='utf8')


OCTETS = lambda b: ''.join('        defb ' + ','.join(map(str, b[i:i + 16])) + '\n' for i in range(0, len(b), 16))


def table_partie(rom, partie, dossier):
    """Banque de tables d'une partie, vue en $8000 : poses du heros, poses des autres objets, etapes de l'animation du decor."""
    mot = lambda a: rom[a] | rom[a + 1] << 8
    cles, anim = {}, {}
    for l in open(dossier / 'index.txt'):
        q = l.split()
        if q[0] == 'anim':
            anim.setdefault((int(q[1]), int(q[2])), {})[int(q[3])] = bytes.fromhex(q[4])
        else:
            cles[int(q[0])] = int(q[1])
    ninja = [cles.get(0x10000 + i, 255) for i in range(256)]
    autres = {c: n for c, n in cles.items() if c < 0x10000}
    pages = sorted({c >> 8 for c in autres})
    haut = [pages.index(h) if h in pages else 255 for h in range(256)]
    page = [autres.get(h << 8 | b, 255) for h in pages for b in range(256)]
    d = mot(0x20BC + 2 * partie)                    # sub_1983, sub_1992, loc_0B18
    n, t1, t2, banque = rom[d], mot(d + 1), mot(d + 3), rom[d + 5]
    etapes, melees = [], 0
    for i in range(n):
        dest, source, k = mot(t1 + 4 * i) & 0x3FFF, mot(t1 + 4 * i + 2), rom[mot(t2 + 2 * i)]
        s = banque * 0x4000 + (source & 0x3FFF)
        charge = {dest // 32 + j: rom[s + 32 * j:s + 32 * j + 32] for j in range(k)}
        vus = {g for g, t in anim.items() if all(charge.get(x) == o for x, o in t.items())}
        vus = {(j, min(p for i, p in vus if i == j)) for j, _ in vus}
        melees += len(vus) > 2
        etapes += (sorted(vus) + [(255, 0)] * 2)[:2]
    if melees:
        print(f'partie {partie >> 2}-{partie & 3} : {melees} etapes touchent plus de deux groupes, deux suivis')
    b = bytes(ninja + haut + page).ljust(0x3E00, b'\xff') + bytes(x for e in etapes for x in e)
    assert len(b) <= 0x4000 and n < 129
    return b.ljust(0x4000, b'\xff'), n


def tables(rom, donnees, sortie):
    """donnees : un dossier par partie, nomme stage et acte du jeu (02, 03, 11...), avec ps, poses, fixes et index.txt."""
    rom, sortie = open(rom, 'rb').read(), Path(sortie)
    niv = (0, 2, 5, 7)
    couleurs = b''.join(bytes((niv[c & 3] << 4 | niv[c >> 4], niv[c >> 2 & 3])) for c in range(64))
    fiches, suite, banque, vues = [0] * 160, b'', 18, {}
    for d in sorted(Path(donnees).iterdir()):
        if not (d / 'ps.bin').exists():
            continue
        p = int(d.name[0]) * 4 + int(d.name[1])
        t, n = table_partie(rom, p, d)
        f = []
        for q in ((d / 'ps.bin').read_bytes(), (d / 'poses.bin').read_bytes(), (d / 'fixes.bin').read_bytes(), t):
            if q not in vues:
                vues[q], banque, suite = banque, banque + len(q) // 0x4000, suite + q
            f.append(vues[q])
        fiches[5 * p:5 * p + 5] = f + [n]
    assert banque <= 256, f'{banque} banques, 256 au plus'
    (sortie / 'parties.bin').write_bytes(suite)
    (sortie / 'tables.inc').write_text('couleurs:\n' + OCTETS(couleurs) + 'parties:                        ; ecran, poses, fixes, tables, etapes ; 0 = absente\n' + OCTETS(fiches))
    (sortie / 'banques.inc').write_text('defc pose_ninja = $8000\ndefc pose_haut = $8100\ndefc pose_autres = $8200\ndefc anim_table = $BE00\n')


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
        for n in 'msx_wfc msx_sat_upload msx_outi32 msx_names20 msx_vclear msx_isr msx_pal msx_objet msx_partie msx_suite msx_fin'.split():
            m.write(f'{n} equ ${s[n]:04X}\n')


def ranger(bins, sortie):
    b = Path(bins)
    lire = lambda p: p.read_bytes()
    boot, liaison, moteur, menu = (lire(b / f'foret_{n}.bin') for n in ('BOOT', 'LIAISON', 'MOTEUR', 'MENU'))
    assert len(boot) <= 0x100 and len(liaison) <= 0x800 and len(moteur) <= 0x4000, (len(boot), len(liaison), len(moteur))
    sms = lire(b / 'fixe.bin')
    assert len(sms) == 0x8000
    for i in range(2, 16):
        q = lire(b / f'banque{i:02}.bin')
        assert len(q) == 0x4000, i
        sms += q
    r = ((boot.ljust(0x100, b'\xff') + liaison).ljust(0x900, b'\xff') + menu).ljust(0x4000, b'\xff') + sms + moteur.ljust(0x4000, b'\xff')
    r += lire(b / 'parties.bin')
    print(f'liaison {len(liaison)} octets, moteur {len(moteur)}, cartouche {len(r) // 1024} Ko')
    open(sortie, 'wb').write(r.ljust(1 << (len(r) - 1).bit_length(), b'\xff'))


globals()[sys.argv[1]](*sys.argv[2:])
