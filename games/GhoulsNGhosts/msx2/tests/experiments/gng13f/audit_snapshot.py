"""Compare a snapshot candidate to a GNG13H cache_route.tcl reference.

Usage: audit_snapshot.py BASE_ROM CANDIDATE_ROM CAPTURE_DIR CANDIDATE_PREFIX
The Tcl oracle checks the immutable pool and every completed hidden stripe.
This audit also checks the independent page capture and simulation oracles.
"""
from collections import Counter
from pathlib import Path
from statistics import mean
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[3]))
from check_bitmap import check_capture, CAPTURE_SIZE


def rows(prefix, ext):
    return [line.split() for line in Path(str(prefix) + ext).read_text().splitlines()]


def audit_route(cart, prefix, page_oracle=check_capture):
    events = rows(prefix, '.cache')
    ticks = [row for row in events if row[0] != 'present']
    times = [float(row[1]) for row in ticks]
    presents = [float(row[2]) for row in events if row[0] == 'present']
    assert [int(row[0]) for row in ticks] == list(range(1, 801))
    assert all(a < b for a, b in zip(times, times[1:]))
    assert len(presents) > 1 and all(a < b for a, b in zip(presents, presents[1:]))
    assert all(row[1] == '0' for row in rows(prefix, ''))
    camera = rows(prefix, '.camera')
    origin = [int(row[4]) for row in camera]
    shown = [x + ((int(row[5]) + 8) % 16 - 8) for x, row in zip(origin, camera)]
    lag = [abs(int(row[2]) - x) for row, x in zip(camera, shown)]
    assert max(abs(a - b) for a, b in zip(shown, shown[1:])) <= 2
    flips = sum(a != b for a, b in zip(origin, origin[1:]))
    pages = Path(str(prefix) + '.pages').read_bytes()
    assert len(pages) == (flips + 1) * CAPTURE_SIZE
    for offset in range(0, len(pages), CAPTURE_SIZE):
        page_oracle(cart, pages[offset:offset + CAPTURE_SIZE])
    span = times[-1] - times[0]
    print(prefix.name, 'ticks/s', round(799 / span, 3), 'SAT/s', round(len(presents) / span, 3),
          'max SAT gap ms', round(1000 * max(b-a for a, b in zip(presents, presents[1:])), 3),
          'lag mean/max', round(mean(lag), 3), max(lag), 'pages', flips+1)


def audit_snapshot(prefix, require_concurrency=True):
    events = rows(prefix, '.snapshot')
    counts = Counter()
    pending = False
    issued = paints = 0
    for kind, *data in events:
        counts[kind] += 1
        if kind == 'begin':
            assert not pending
            pending = True
            issued = paints = 0
        elif kind == 'paint':
            assert pending and data[1] != data[2]
            paints += 1
        elif kind == 'issue':
            assert pending and data[1] == '0'
            issued += 1
        elif kind == 'finish':
            assert pending and int(data[2]) == issued and int(data[4]) == paints
            pending = False
            counts['verified_bytes'] += int(data[5])
            counts['paint_during_completed_stripe'] += paints
            counts['stripes_with_paint'] += bool(paints)
        elif kind == 'empty':
            assert not pending
        else:
            raise AssertionError((kind, data))
    assert counts['finish'] > 0
    if require_concurrency:
        assert counts['paint_during_completed_stripe'] > 0
    print(prefix.name, dict(counts), 'unfinished at route end', pending)


def main(base, candidate, directory, name):
    for zone in (0, 1):
        ref = directory / f'base-{zone}'
        trial = directory / f'{name}-{zone}'
        baseline_trace = Path(str(ref) + '.trace').read_bytes()
        assert len(baseline_trace) == 800 * 1153
        assert baseline_trace == Path(str(trial) + '.trace').read_bytes()
        audit_route(base, ref)
        audit_route(candidate, trial)
        audit_snapshot(trial)


if __name__ == '__main__':
    main(Path(sys.argv[1]).read_bytes(), Path(sys.argv[2]).read_bytes(), Path(sys.argv[3]), sys.argv[4])
