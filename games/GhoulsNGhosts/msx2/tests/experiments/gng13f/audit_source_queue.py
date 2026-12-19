"""Compare a source SMS trace with the general-mode MSX2 trace prefix."""
import argparse
from pathlib import Path


RECORD_SIZE = 1156


def rows(prefix, suffix):
    return [line.split() for line in prefix.with_suffix(suffix).read_text().splitlines()]


def check_services(target, candidate, ticks):
    services = {}
    leaves = set()
    for row in rows(target, '.services'):
        tick = int(row[0])
        if row[1] == 'leave':
            leaves.add(tick)
        if row[1] == '0684' and row[7] == '1' and 1 <= tick < ticks:
            services[tick] = services.get(tick, 0) + 1
    # The source capture stops before simulating the last tick. When the
    # game remains in the selected general zone, one service is expected
    # at each completed logical boundary.
    start_zone = candidate[1]
    wrong = []
    checked = 0
    for tick in range(1, ticks):
        current = candidate[(tick - 1) * RECORD_SIZE + 1]
        following = candidate[tick * RECORD_SIZE + 1]
        if current == following == start_zone and tick not in leaves:
            checked += 1
            if services.get(tick, 0) != 1:
                wrong.append(tick)
    return checked, wrong, len(leaves)


def audit(source, target):
    reference = source.with_suffix('.trace').read_bytes()
    candidate = target.with_suffix('.trace').read_bytes()
    assert reference and len(reference) % RECORD_SIZE == 0
    assert len(candidate) >= len(reference)
    ticks = len(reference) // RECORD_SIZE
    first = next((index for index, (a, b) in enumerate(zip(reference, candidate)) if a != b), None)
    a_flags, b_flags = rows(source, '.flags'), rows(target, '.flags')
    assert len(a_flags) == ticks and len(b_flags) >= ticks
    flags = [int(a[0]) for a, b in zip(a_flags, b_flags) if a[4:7] != b[4:7]]
    checked, wrong, leaves = check_services(target, candidate, ticks)
    print(ticks, 'ticks, first trace difference',
          None if first is None else (first // RECORD_SIZE + 1, first % RECORD_SIZE),
          'queue differences', len(flags), 'bad service counts', len(wrong))
    if flags:
        print('first queue difference', flags[0])
    if wrong:
        print('first bad service count at tick', wrong[0])
    return first is not None or bool(flags) or bool(wrong)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source', type=Path)
    parser.add_argument('target', type=Path)
    args = parser.parse_args()
    raise SystemExit(audit(args.source, args.target))
