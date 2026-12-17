#!/usr/bin/env python3
"""Mesure et profil d'une ROM MSX2 (ASCII8) sous l'emulateur msxemu.

Preparation (dans ce dossier) : gcc -O2 -shared -fPIC -o msxemu_new.so msxemu.c
Usage :
  python3 measure_emu.py mesure <rom> <etage2.bin>
  python3 measure_emu.py profil <rom> <etage2.bin> [etage2.map]
Scenario : 500 images de boot, puis marche a droite (fleche droite maintenue).
mesure : images de jeu/s (compteur $DFF9), images ecran/s (bascules de $F00D), part des commandes VDP.
profil : repartition du temps CPU sur 1000 images : jeu SMS, moteur (banque 51), etage 2 ; avec le .map,
         les routines de l'etage 2 les plus couteuses. Dans msxemu.c, le temps passe dans la banque 51
         (fenetre $A000-$BFFF) est range a l'adresse +$2000 de l'histogramme pour le distinguer du jeu."""
import ctypes, os, re, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import harness

def make_emu(rom, st2):
    e = harness.Emu.__new__(harness.Emu); e.lib = ctypes.CDLL(os.path.join(HERE, 'msxemu_new.so')); L = e.lib
    L.get_vram.restype = ctypes.POINTER(ctypes.c_uint8); L.get_ram.restype = ctypes.POINTER(ctypes.c_uint8)
    L.get_pal.restype = ctypes.POINTER(ctypes.c_int); L.get_vreg.restype = ctypes.POINTER(ctypes.c_uint8)
    L.get_cycles.restype = ctypes.c_uint64
    e.hist = (ctypes.c_uint64 * 65536)(); e.rom = rom; e.st = st2
    L.sys_set_mapper(1); L.sys_init(rom, len(rom), st2, len(st2), e.hist)
    return e

def measure(rom, st2, total=1700, boot=500, walk=(500, 1500)):
    e = make_emu(rom, st2); prev_ep = prev_g = None; flips = games = 0; cmd0 = 0
    for f in range(total):
        e.key(8, 0x7F if walk[0] <= f < walk[1] else 0xFF); e.run(1)
        r = e.ram(); ep = int(r[0xF00D]); g = int(r[0xDFF9])
        if f >= boot:
            if prev_ep is not None and ep != prev_ep: flips += 1
            if prev_g is not None: games += (g - prev_g) & 255
        else:
            cmd0 = e.stats()[0]
        prev_ep, prev_g = ep, g
    s = e.stats(); n = total - boot; sec = n / 50
    return dict(sec=sec, game_ips=games / sec, screen_ips=flips / sec, cmd_share=(s[0] - cmd0) / (n * 71591))

def parse_map(path):
    d = {}
    for l in open(path):
        m = re.match(r'^(\w+)\s*=\s*\$([0-9A-Fa-f]+)', l)
        if m: d.setdefault(m.group(1), int(m.group(2), 16))
    return d

def profile(rom, st2, mapfile=None, boot=500, n=1000, top=20):
    e = make_emu(rom, st2)
    for _ in range(boot): e.key(8, 0xFF); e.run(1)
    for i in range(65536): e.hist[i] = 0
    for _ in range(n): e.key(8, 0x7F); e.run(1)
    h = np.ctypeslib.as_array(e.hist).copy(); tot = n * 71591
    reg = {'jeu SMS': h[0:0xC000].sum(), 'moteur (banque 51)': h[0xC000:0xE000].sum(), 'etage 2': h[0xE000:0xF000].sum()}
    out = {k: round(v / tot * 100, 1) for k, v in reg.items()}
    if mapfile:
        syms = sorted((v, k) for k, v in parse_map(mapfile).items() if 0xE000 <= v < 0xF000)
        acc = {}
        for a in range(0xE000, 0xF000):
            if h[a]:
                c = [k for v, k in syms if v <= a]
                acc[c[-1] if c else '?'] = acc.get(c[-1] if c else '?', 0) + int(h[a])
        out['etage2_top'] = [(k, round(v / tot * 100, 1)) for k, v in sorted(acc.items(), key=lambda x: -x[1])[:top]]
    return out

if __name__ == '__main__':
    mode, rom, st2 = sys.argv[1], open(sys.argv[2], 'rb').read(), open(sys.argv[3], 'rb').read()
    print(measure(rom, st2) if mode == 'mesure' else profile(rom, st2, sys.argv[4] if len(sys.argv) > 4 else None))
