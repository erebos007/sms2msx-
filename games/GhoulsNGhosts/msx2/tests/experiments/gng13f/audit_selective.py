"""Audit selective_route.tcl captures against the same GNG13H reference."""
from pathlib import Path
import sys

from audit_snapshot import audit_route, rows


def main(base, candidate, directory, name):
    for zone in (0, 1):
        ref = directory / f'base-{zone}'
        trial = directory / f'{name}-{zone}'
        baseline_trace = Path(str(ref) + '.trace').read_bytes()
        assert len(baseline_trace) == 800 * 1153
        assert baseline_trace == Path(str(trial) + '.trace').read_bytes()
        audit_route(base, ref)
        audit_route(candidate, trial)
        events = rows(trial, '.selective')
        assert events and all(event[0] == 'stripe' for event in events)
        counts = [(int(event[2]), int(event[3])) for event in events]
        assert all(0 <= kept <= original <= 16 for original, kept in counts)
        print(trial.name, 'stripes with actors', len(events),
              'retained backup rectangles', sum(kept for _, kept in counts),
              'empty intersections', sum(kept == original for original, kept in counts),
              'partly retained', sum(0 < kept < original for original, kept in counts))


if __name__ == '__main__':
    main(Path(sys.argv[1]).read_bytes(), Path(sys.argv[2]).read_bytes(), Path(sys.argv[3]), sys.argv[4])
