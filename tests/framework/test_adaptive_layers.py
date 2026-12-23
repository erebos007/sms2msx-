"""Qualifie adaptive_layers.inc sous openMSX, sans ROM ni actif de jeu.
Lancer depuis la racine du depot, DevEnv active.
Verifie : aucun tick perdu, une manette par tick, vitesse exacte, priorite des couches.
"""
from pathlib import Path
import os
import re
import shutil
import subprocess
import tempfile
from openmsx_session import run_openmsx

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
INC = ROOT/'src/backend/msx2/adaptive_layers.inc'


def build(work, patch=None):
    work.mkdir()
    text = INC.read_text()
    if patch:
        assert text.count(patch[0]) == 1, patch
        text = text.replace(*patch)
    (work/'adaptive_layers.inc').write_text(text)
    asm = work/'fixture.asm'
    source = (HERE/'adaptive_layers_fixture.asm').read_text()
    asm.write_text(source.replace('src/backend/msx2/adaptive_layers.inc', str(work/'adaptive_layers.inc')))
    subprocess.run(['z88dk-z80asm', '-b', '-m', str(asm)], cwd=ROOT, check=True)
    begin = re.search(r'^measure_start\s*= \$([0-9A-Fa-f]+)', asm.with_suffix('.map').read_text(), re.M)[1]
    return asm.with_suffix('.bin'), begin


def run(work, image, name, hz=50, game=50, mode=2, load=0, heavy=0):
    rom, begin = image
    folder = work/name
    folder.mkdir()
    out = folder/'marks.txt'
    old = dict(os.environ)
    try:
        os.environ.update(HZ=str(hz), GAME=str(game), MODE=str(mode), LOAD=str(load),
                          HEAVY=str(heavy), BEGIN='0x'+begin, OUT=str(out))
        run_openmsx(folder, rom, HERE/'adaptive_layers_fixture.tcl')
    finally:
        os.environ.clear()
        os.environ.update(old)
    rows = [r.split() for r in out.read_text().splitlines()]
    assert rows[-1][0] == 'end', 'capture incomplete'
    r = dict(tick=[], base=[], heavy=[], due=[], step=[])
    for kind, value, when in rows[:-1]:
        r[kind].append((int(value), float(when)))
    # Un pas lance entre la fin d'une couche et le VBlank ecrirait dans la page visible.
    shown = waiting = 0
    for kind, _, _ in rows[:-1]:
        waiting = kind == 'heavy' or waiting and kind != 'due'
        shown += kind == 'step' and bool(waiting)
    r['visible'] = shown
    r['debt'], r['lost'] = int(rows[-1][1]), int(rows[-1][2])
    r['rate'] = {k: len(r[k])/12 for k in ('tick', 'base', 'heavy')}
    # Les VBlanks vus avant la mesure decalent l'indice de manette.
    owed = []
    first = None
    for i, (n, _) in enumerate(r['due']):
        owed += [i]*n
    r['owed'] = owed
    pads = [v for v, _ in r['tick']]
    r['pads'] = pads
    return r


def pads_exact(r):
    """Chaque tick recoit la lecture du VBlank ou il est devenu du."""
    # Les premiers ticks peuvent dater d'avant la mesure : aligner par la fin.
    due = r['owed']
    done = len(due)-r['debt']
    due = due[:done]
    pads = r['pads'][-len(due):]
    if len(pads) != len(due):
        return False
    shift = (pads[0]-due[0]) % 256
    return all((p-d) % 256 == shift for p, d in zip(pads, due))


def show(label, r):
    ages = [v for v, _ in r['heavy']]
    print(f"{label:38s} ticks {r['rate']['tick']:.2f}/s  base {r['rate']['base']:.2f}/s  "
          f"lourd {r['rate']['heavy']:.2f}/s  age max {max(ages, default=0)}  perdus {r['lost']}  dette {r['debt']}")


def main():
    with tempfile.TemporaryDirectory(prefix='sms2msx-couches-') as name:
        w = Path(name)
        image = build(w/'bon')
        for hz, game in ((50, 50), (60, 50), (60, 60), (50, 60)):
            r = run(w, image, f'vitesse-{hz}-{game}', hz, game)
            show(f'{hz} Hz, {game} ticks/s, sans couche lourde', r)
            real = r['rate']['tick']/game
            assert 0.99 < real < 1.01 and r['lost'] == 0 and r['debt'] <= 2 and pads_exact(r)
        size = 'defc ALAY_SIZE    = 20'
        direct = build(w/'direct', (size, 'defc ALAY_DIRECT = 1\n'+size))
        close = build(w/'proche', (size, 'defc ALAY_AGE = 1\n'+size))
        for steps in (8, 12, 16, 20):
            a = run(w, image, f'tout-{steps}', mode=1, heavy=steps)
            b = run(w, image, f'couches-{steps}', heavy=steps)
            c = run(w, close, f'proche-{steps}', heavy=steps)
            d = run(w, direct, f'direct-{steps}', heavy=steps)
            e = run(w, direct, f'reprise-{steps}', mode=3, heavy=steps)
            for label, r in (('tout ou rien', a), ('couches', b), ('couches, ALAY_AGE=1', c),
                             ('page visible', d), ('page visible, reprise', e)):
                show(f'{steps} ms, {label}', r)
                assert 49.5 < r['rate']['tick'] < 50.6 and r['lost'] == 0 and pads_exact(r)
                assert max([v for v, _ in r['heavy']] or [0]) <= 4
            assert b['visible'] == c['visible'] == 0
            # La base passe devant : la couche lourde cede une partie de sa cadence.
            assert b['rate']['base'] >= 46 and b['rate']['base'] > a['rate']['base']+1
            assert b['rate']['heavy'] >= 0.65*a['rate']['base']
            assert c['rate']['heavy'] >= b['rate']['heavy']-0.2
            assert e['rate']['heavy'] > d['rate']['heavy']+3
            if steps <= 12:
                assert e['rate']['base'] >= 49
        r = run(w, image, 'pointe', load=1, heavy=8)
        show('pointe : 20 ticks de 24 ms', r)
        assert r['lost'] == 0 and 49.5 < r['rate']['tick'] < 50.6 and pads_exact(r)
        assert r['visible'] == 0
        r = run(w, image, 'surcharge', load=2, heavy=8)
        show('surcharge : 40 ticks de 30 ms', r)
        missing = len(r['owed'])-len(r['tick'])-r['debt']
        assert r['lost'] > 0 and abs(missing-r['lost']) <= 1, (missing, r['lost'])
        r = run(w, image, 'chargement', load=3, heavy=8)
        show('chargement de 500 ms suspendu', r)
        assert r['lost'] == 0
        due = sum(n for n, _ in r['due'])
        assert abs(due/12-50) < 0.6, 'le son doit rester servi pendant le chargement'
        gaps = [b[1]-a[1] for a, b in zip(r['tick'], r['tick'][1:])]
        stop = gaps.index(max(gaps))
        assert max(gaps) > 0.45 and min(gaps[stop+1:stop+20]) > 0.010, 'rafale apres chargement'

        # Controles volontairement fautifs : le test doit les refuser.
        bad = build(w/'faux-manette', ('    sub (hl)\n    neg\n    and 7\n', '    ld a,(hl)\n    and 7\n'))
        r = run(w, bad, 'faux-manette-run', load=1, heavy=8)
        assert not pads_exact(r), 'lecture de manette fautive non detectee'
        print('controle fautif : derniere manette au lieu de la file, detecte')
        bad = build(w/'faux-priorite', ('    or a\n    jr z,alay_heavy_yes\n    cp', '    or a\n    jr alay_heavy_yes\n    cp'))
        r = run(w, bad, 'faux-priorite-run', heavy=20)
        assert r['rate']['base'] < 45 or r['lost'], 'priorite fautive non detectee'
        print('controle fautif : couche lourde prioritaire, detecte')
        bad = build(w/'faux-page', ('    ld a,(alay_flip)\n    or a\n    jr nz,alay_heavy_no\n', ''))
        r = run(w, bad, 'faux-page-run', mode=3, heavy=16)
        assert r['visible'], 'dessin dans la page visible non detecte'
        print('controle fautif : dessin avant la bascule de page, detecte')
    print('PASS: cadence en couches ; charge synthetique, pas une cadence de jeu.')


if __name__ == '__main__':
    main()
