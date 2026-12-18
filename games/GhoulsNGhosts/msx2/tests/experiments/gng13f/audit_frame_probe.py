"""Summarize consecutive sampled visible states, not rasterized FPS."""
from pathlib import Path
import sys


def changes(times, values):
    transitions = [i for i in range(1, len(values)) if values[i] != values[i-1]]
    duration = times[-1]-times[0]
    edges = [0, *transitions, len(values)-1]
    gap = max(times[b]-times[a] for a, b in zip(edges, edges[1:]))
    return round(len(transitions)/duration, 3), round(1000*gap, 3)


def audit(path):
    rows = [line.split() for line in path.read_text().splitlines()]
    assert len(rows) > 500
    times = [float(row[1]) for row in rows]
    assert all(a < b for a, b in zip(times, times[1:]))
    print(path.name, 'frames', len(rows), 'samples/s', round((len(rows)-1)/(times[-1]-times[0]), 3),
          'state changes/s and longest unchanged gap ms')
    for label, columns in (('geometry', (2,)), ('bitmap+geometry', (2, 3)),
                           ('active sprite data', (4,)), ('combined', (2, 3, 4, 5))):
        print(' ', label, changes(times, [tuple(row[i] for i in columns) for row in rows]))


if __name__ == '__main__':
    for name in sys.argv[1:]:
        audit(Path(name))
