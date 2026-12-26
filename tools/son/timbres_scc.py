#!/usr/bin/env python3
"""Timbres et volumes de la SCC pour sn76489_scc.inc, option SCC_RONDE.

  timbres_scc.py > src/backend/msx2plus/scc_ronde.inc

Changer VOIX : harmoniques de l'onde (la premiere est la note), force. 1.0 = le volume de la puce SMS ; 15 au plus.
Les deux doublures partagent la meme onde : la SCC n'en a que quatre pour cinq voix."""
import math

VOIX = [('note 1 (melodie)', [1, .55, .42, .28, .18, .1], 1.6),
        ('note 2 (basse)', [1, .4, .12], 1.7),
        ('note 3 (accompagnement)', [1, .45, .35, .2], 1.1),
        ('note 1, une octave dessous', [1, .15], 1.1),
        ('note 2, une octave dessous', None, 1.1)]


def onde(h):
    w = [sum(a * math.sin(2 * math.pi * (k + 1) * (i + .5) / 32) for k, a in enumerate(h)) for i in range(32)]
    m = max(map(abs, w))
    return [round(127 * x / m) & 255 for x in w]


def niveaux(force):
    return [min(15, max(1, int(15 * 10 ** (-a / 10) * force + .5))) for a in range(15)] + [0]


if __name__ == '__main__':
    print('; Timbres ronds de la SCC : ondes, puis volumes par attenuation. Fait par tools/son/timbres_scc.py, ne pas modifier ici.')
    print('sc_ondes:')
    for n, h, _ in VOIX:
        if h:
            w = onde(h)
            print(f'        ; {n}')
            for i in (0, 16):
                print('        defb ' + ','.join(map(str, w[i:i + 16])))
    print('sn_scc_table:')
    for n, _, f in VOIX:
        print('        defb ' + ','.join(map(str, niveaux(f))) + f'   ; {n}')
