#!/usr/bin/env python3
"""Touches pour ref_sms.c et le banc MSX, un octet par pas : titre, menu, puis jeu au hasard.

  touches.py SORTIE GRAINE PAS [carte]

carte : pendant la manche, Pause puis bas, pour faire defiler toute la carte."""
import random
import sys


def main(sortie, graine, pas, mode=''):
    r, t = random.Random(int(graine)), [0] * int(pas)

    def tenir(debut, n, v):
        for i in range(debut, min(debut + n, len(t))):
            t[i] = v
    tenir(120, 4, 16)                   # titre -> menu
    tenir(170, 4, 16)                   # valider
    tenir(260, 4, 16)                   # presentation de la manche
    tenir(420, 4, 16)
    i = 600
    if mode == 'carte':
        t[i] = 128
        tenir(i + 2, len(t), 2)
        main_sortie(sortie, t)
        return
    while i < len(t):
        n = r.randrange(6, 50)
        v = r.choice((0, 4, 4, 8, 8, 4, 8, 20, 24, 36, 40, 16, 32, 2))
        tenir(i, n, v & 15)
        if v & 48:
            tenir(i + 2, 3, v)
        i += n
    main_sortie(sortie, t)


def main_sortie(sortie, t):
    open(sortie, 'wb').write(bytes(t))


main(*sys.argv[1:])
