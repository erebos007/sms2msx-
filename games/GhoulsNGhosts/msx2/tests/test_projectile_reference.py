"""Gearsystem default-weapon reference, compare the pre-SAT logical cells.
Usage: test_projectile_reference.py original.sms baseline_trace candidate_trace
Controller inputs only; align first press at MSX logical tick 8. Gearsystem
samples at frame boundaries; MSX samples actual renderer publications.
"""
from pathlib import Path
import hashlib
import tempfile
import sys
from test_charge_reference import Gear
from test_spell_effect_cells import entries


def projectiles(data):
    return [c for c in entries(data, 3, 208) if 28 <= c[2] < 44]


def reference(rom):
    assert hashlib.sha256(rom.read_bytes()).hexdigest() == '19b2d692a9a57aac3ab465a352c5e7d7f4b0f08a7ffaa27cc716c644876c58fb'
    result = {}
    with tempfile.TemporaryDirectory() as work:
        g = Gear(work, rom)
        try:
            g.step(360); g.button('press'); g.step(); g.button('release'); g.step(280)
            for i in range(150):
                a = g.read()
                if a[0x302] and a[0x31] == 0:
                    break
                g.step()
            else:
                raise AssertionError('game not reached')
            g.step(8)
            for i in range(80):
                if i % 18 == 0:
                    g.button('press')
                if i % 18 == 3:
                    g.button('release')
                g.step(); a = g.read()
                assert a[0x41] == 0
                cells = projectiles(a[0x200:0x2c0])
                result[i+1] = cells
                print(i+1, a[0x41], a[0x317], cells)
        finally:
            g.close()
    return result


def compare(ref, path):
    count = 0
    for line in path.read_text().splitlines():
        t, _, _, _, _, _, raw, *_ = line.split()
        tick = int(t)-8
        if tick not in ref:
            continue
        actual = projectiles(bytes.fromhex(raw))
        assert actual == ref[tick], (path, tick, actual, ref[tick])
        count += 1
    assert count >= 20
    print('PASS:', path.name, count, 'exact pre-SAT projectile lists')


if __name__ == '__main__':
    rom, *traces = map(Path, sys.argv[1:])
    ref = reference(rom.resolve())
    for path in traces:
        compare(ref, path)
