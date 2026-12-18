"""Default weapon replay, compare actual SAT uploads and estimated admission.
Usage: test_projectile_scanline.py baseline.rom candidate.rom [evidence_dir]
No injected equipment, pose, or SAT. Only keyboard input.
"""
from collections import Counter
from pathlib import Path
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[4]
sys.path.insert(0, str(ROOT / 'tests/framework'))
from openmsx_session import run_openmsx
from sprite_scanline import blocked_rows
from test_spell_effect_cells import SCRIPT, entries

CAPTURE = SCRIPT.replace('0x8400 {$tick>0 && [b 0xe760]}',
    '0x8400 {$tick>0 && [b 0xe760] && [b 0xe707]==32}').replace(
    '0x3ce {$pending}', '0xec28 {$pending}').replace(
    'if {$tick==8} {debug write memory 0xc045 0; keymatrixdown 8 1}', '''if {$tick%18==8} {keymatrixdown 8 1}
 if {$tick%18==11} {keymatrixup 8 1}
 if {$tick==100} {keymatrixdown 8 16}
 if {$tick==120} {keymatrixup 8 16}''').replace(
    'if {$tick==94} {keymatrixup 8 1}', '').replace('$tick==115', '$tick==200').replace(
    'set pending 1', '''set pending 1
 set pre [binary encode hex [debug read_block VRAM 0x3800 2048]]
 set inkall [binary encode hex [debug read_block memory 0xef00 2048]]''').replace(
    '$raw $source $inks', '$raw $pre $inkall')


def audit(lines):
    totals = Counter()
    frames = {}
    for line in lines:
        tick, charge, pose, cached, dx, dy, *data = line.split()
        raw, src, ink, sat, sct, pat = map(bytes.fromhex, data)
        dx, dy = int(dx), int(dy)
        attrs = list(entries(sat, 4, 216))
        cells = [c for c in entries(raw, 3, 208) if 28 <= c[2] < 44]
        count = Counter(cells=len(cells))
        used = set()
        for y, x, k in cells:
            mask = src[(k & 254)*8:(k & 254)*8+16]
            inks = bytes(v & 15 for v in ink[(k & 254)*8:(k & 254)*8+16])
            found = None
            for j, (sy, sx, p, _) in enumerate(attrs):
                if sy != (y+dy) % 256:
                    continue
                for half in (0, 1):
                    if (j, half) in used or (sx+half*8) % 256 != (x+dx) % 256:
                        continue
                    off = p*8+half*16
                    colour = sct[j*16:j*16+16]
                    if pat[off:off+16] == mask and all(not m or c == v for m,c,v in zip(mask,colour,inks)):
                        found = (j, half, colour)
                        break
                if found is not None:
                    break
            assert found is not None, (tick, y, x, k, 'missing source mask/ink')
            j, half, colour = found
            used.add((j, half))
            lost = blocked_rows(attrs, j, mask, colour)
            count.update(blocked_rows=len(lost), blocked_cells=bool(lost), right_half=half)
        frames[int(tick)] = (cells, count)
        totals.update(count)
    assert totals['cells'] >= 150
    single = [c for _,c in frames.values() if c['cells'] == 3]
    assert len(single) >= 10
    totals['single_frames'] = len(single)
    totals['single_blocked_rows'] = sum(c['blocked_rows'] for c in single)
    return totals, frames


def capture(rom):
    with tempfile.TemporaryDirectory() as name:
        w = Path(name)
        script = w/'shots.tcl'
        script.write_text(CAPTURE.replace('open trace', f'open {{{w}/trace}}'))
        run_openmsx(w, rom, script, 'ASCII8')
        return (w/'trace').read_text()


def main():
    results = []
    for i, arg in enumerate(sys.argv[1:3]):
        data = capture(Path(arg).resolve())
        if len(sys.argv) > 3:
            Path(sys.argv[3], f'projectiles-{i}.txt').write_text(data)
        totals, frames = audit(data.splitlines())
        print(Path(arg).name, dict(totals), 'publications', len(frames))
        results.append((totals, frames))
    (a, fa), (b, fb) = results
    common = [k for k in fa.keys() & fb.keys() if fa[k][0] and fa[k][0] == fb[k][0]]
    before = sum(fa[k][1]['blocked_rows'] for k in common)
    after = sum(fb[k][1]['blocked_rows'] for k in common)
    print('Matched source SAT at', len(common), 'ticks;', sum(fa[k][1]['cells'] for k in common), 'cells;', before, '->', after, 'blocked rows')
    assert len(common) >= 20 and after < before
    assert a['single_blocked_rows'] > 0 and b['single_blocked_rows'] == 0
    assert b['right_half'] > 0
    print('PASS: exact cell masks and visible inks; lossless packing reduces scanline pressure')


if __name__ == '__main__':
    main()
