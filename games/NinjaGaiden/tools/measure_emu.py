#!/usr/bin/env python3
"""Mesure de reference sur l'emulateur msxemu (ASCII8). Usage : measure_emu.py <rom> <etage2.bin>
Compile d'abord : gcc -O2 -shared -fPIC -o msxemu.so msxemu.c"""
import ctypes, sys, numpy as np
def make_emu(rom, st2, lib='./msxemu.so'):
    L = ctypes.CDLL(lib)
    L.get_ram.restype = ctypes.POINTER(ctypes.c_uint8); L.get_cycles.restype = ctypes.c_uint64
    hist = (ctypes.c_uint64 * 65536)()
    L.sys_set_mapper(1); L.sys_init(rom, len(rom), st2, len(st2), hist)
    return L, hist
def measure(rom, st2, total=1700, boot=500, walk=(500, 1500)):
    L, _ = make_emu(rom, st2); pe = pg = None; flips = games = 0
    for f in range(total):
        L.set_key(8, 0x7F if walk[0] <= f < walk[1] else 0xFF); L.run_frames(1)
        r = np.ctypeslib.as_array(L.get_ram(), shape=(65536,)); ep = int(r[0xF00D]); g = int(r[0xDFF9])
        if f >= boot:
            if pe is not None and ep != pe: flips += 1
            if pg is not None: games += (g - pg) & 255
        pe, pg = ep, g
    sec = (total - boot) / 50
    return {'jeu_i_s': games / sec, 'ecran_i_s': flips / sec}
if __name__ == '__main__':
    print(measure(open(sys.argv[1], 'rb').read(), open(sys.argv[2], 'rb').read()))
