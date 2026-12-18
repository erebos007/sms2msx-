"""Compare GNG10B/10C captures; validate actual HMMM descriptors."""
from collections import Counter
from pathlib import Path
import sys
from test_r18_guard import audit


def check_stripes(prefix, threshold=6, short=16, long=48):
    rows = [list(map(int, row.split())) for row in Path(prefix+'.stripes').read_text().splitlines()]
    assert rows
    for t, ce, camera, origin, sy, dy, ny in rows:
        assert ce == 0 and sy == dy and 0 <= sy < 192 and sy+ny <= 192 and ny > 0, (t, sy, dy, ny)
        distance = abs((camera-origin+128)%256-128)
        expected = min(192-sy, short if distance < threshold else long)
        assert ny == expected, (t, sy, ny, distance, expected)
    counts = Counter(row[-1] for row in rows)
    assert short in counts and long in counts
    print('HMMM descriptors:', len(rows), sorted(counts.items()))


def main(old, base, new, candidate):
    a = audit(Path(old).read_bytes(), base)
    b = audit(Path(new).read_bytes(), candidate)
    assert a['busy'] == b['busy'] == 0
    assert (a['flips'],a['left_flips']) == (b['flips'],b['left_flips'])
    assert b['jumps_gt2'] < a['jumps_gt2'] and b['repeats'] < a['repeats']
    assert b['max_jump'] <= a['max_jump']
    assert b['avg_error'] <= a['avg_error'] + 0.25 and b['max_error'] <= a['max_error'] + 2
    trace = Path(base+'.trace').read_bytes()
    assert len(trace) == 800*1153 and trace == Path(candidate+'.trace').read_bytes()
    check_stripes(candidate)
    print('PASS: fewer jumps/repeats with bounded camera-error tradeoff; identical simulation')


if __name__ == '__main__':
    main(*sys.argv[1:])
