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
            i = t.index('GameMode_Table:\n')            # modes 1 a 10 : une partie
            j = t.index('loc_0EB3:', i)
            t = t[:i] + 'GameMode_Table:\n    db $0F,$C0,$BA\n' + '    db $02\n    dw msx_partie\n' * 10 + t[j:]
        if f.name == 'banque15.asm':                    # region : PAL, sans mesurer la vitesse du processeur
            t = remplace(t, 'b15_loc_BB4E:\n    ld bc,$0A96\n    rst $00', 'b15_loc_BB4E:\n    ld a,$FF\n    jr b15_loc_BB68\n    rst $00')
            t = re.sub(r'(    jr b15_loc_BB68\n)    rst \$00[^\n]*\n    db \d+\n', r'\1    nop\n', t)
        f.write_text(t, encoding='utf8')


def tables(rom, index, poses, sortie):
    rom, sortie = open(rom, 'rb').read(), Path(sortie)
    mot = lambda a: rom[a] | rom[a + 1] << 8
    cles, anim = {}, {}
    for l in open(index):
        q = l.split()
        if q[0] == 'anim':
            anim[int(q[3]), bytes.fromhex(q[4])] = int(q[1]), int(q[2])
        else:
            cles[int(q[0])] = int(q[1])
    ninja = [cles.get(0x10000 + i, 255) for i in range(256)]
    autres = {c: n for c, n in cles.items() if c < 0x10000}
    pages = sorted({c >> 8 for c in autres})
    haut = [pages.index(h) if h in pages else 255 for h in range(256)]
    page = [autres.get(h << 8 | b, 255) for h in pages for b in range(256)]
    # etapes de l'animation du stage 0, acte 2 (sub_1983, sub_1992, loc_0B18)
    d = mot(0x20BC + 2 * 2)
    n, t1, t2, banque = rom[d], mot(d + 1), mot(d + 3), rom[d + 5]
    etapes = []
    for i in range(n):
        dest, source, k = mot(t1 + 4 * i) & 0x3FFF, mot(t1 + 4 * i + 2), rom[mot(t2 + 2 * i)]
        vus = {anim.get((dest // 32 + j, rom[(s := banque * 0x4000 + (source & 0x3FFF) + 32 * j):s + 32])) for j in range(k)} - {None}
        assert len(vus) < 2, f'etape {i} : {vus}'
        etapes.append(vus.pop() if vus else (255, 0))
    print('animation :', etapes)
    niv = (0, 2, 5, 7)
    couleurs = b''.join(bytes((niv[c & 3] << 4 | niv[c >> 4], niv[c >> 2 & 3])) for c in range(64))
    octets = lambda b: ''.join('        defb ' + ','.join(map(str, b[i:i + 16])) + '\n' for i in range(0, len(b), 16))
    paires = [x for e in etapes for x in e]
    (sortie / 'tables.inc').write_text('couleurs:\n' + octets(couleurs) + '        align 256\npose_ninja:\n' + octets(ninja) + 'pose_haut:\n' + octets(haut)
                                       + 'pose_autres:\n' + octets(page) + 'anim_table:\n' + octets(paires))
    b = len(open(poses, 'rb').read()) // 0x4000
    (sortie / 'banques.inc').write_text(f'defc B_POSES = 19\ndefc B_FIXES = {19 + b}\ndefc ANIM_N = {n}\n')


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
        for n in 'msx_wfc msx_sat_upload msx_outi32 msx_names20 msx_vclear msx_isr msx_pal msx_objet msx_partie'.split():
            m.write(f'{n} equ ${s[n]:04X}\n')


def ranger(bins, donnees, sortie):
    b, d = Path(bins), Path(donnees)
    lire = lambda p: p.read_bytes()
    boot, liaison, moteur = lire(b / 'foret_BOOT.bin'), lire(b / 'foret_LIAISON.bin'), lire(b / 'foret_MOTEUR.bin')
    assert len(boot) <= 0x100 and len(liaison) <= 0x800 and len(moteur) <= 0x4000, (len(boot), len(liaison), len(moteur))
    sms = lire(b / 'fixe.bin')
    assert len(sms) == 0x8000
    for i in range(2, 16):
        q = lire(b / f'banque{i:02}.bin')
        assert len(q) == 0x4000, i
        sms += q
    r = (boot.ljust(0x100, b'\xff') + liaison).ljust(0x4000, b'\xff') + sms + moteur.ljust(0x4000, b'\xff')
    for n in ('ps', 'poses', 'fixes'):
        r += lire(d / f'{n}.bin')
    print(f'liaison {len(liaison)} octets, moteur {len(moteur)}, cartouche {len(r) // 1024} Ko')
    open(sortie, 'wb').write(r.ljust(0x80000, b'\xff'))


globals()[sys.argv[1]](*sys.argv[2:])
