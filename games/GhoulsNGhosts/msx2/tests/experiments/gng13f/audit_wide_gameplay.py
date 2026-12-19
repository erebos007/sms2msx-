"""Check actual zone routes and optionally compare a fixed-input reference."""
import argparse
from pathlib import Path


RECORD_SIZE = 1156


def audit(prefix, zone, ticks):
    path = Path(f'{prefix}-z{zone}')
    rows = [line.split() for line in path.with_suffix('.play').read_text().splitlines()]
    trace = path.with_suffix('.trace').read_bytes()
    assert rows[-1][:2] == ['finish', str(ticks)], (zone, rows[-1])
    assert len(trace) == ticks * RECORD_SIZE, zone
    samples = [row for row in rows if row[0] == 'tick']
    assert int(samples[0][3]) == zone and all(row[11] == '0' for row in samples), zone
    held = 0
    for offset in range(0, len(trace), RECORD_SIZE):
        held |= trace[offset + 2]
    assert held & 60 == 60, (zone, held)  # left, right, fire, jump
    assert len({row[6] for row in samples}) > 1, (zone, 'X')
    assert len({row[7] for row in samples}) > 1, (zone, 'Y')
    duration = float(samples[-1][2]) - float(samples[0][2])
    zones = sorted({int(row[3]) for row in samples})
    print(zone, 'visited', zones, f'{(int(samples[-1][1])-1)/duration:.2f} ticks/s', end='')
    windows = [row for row in rows if row[0] == 'job']
    continued = sum(int(row[3]) > 0 for row in windows)
    if windows:
        print(f', {len(windows)} windows, {continued} continued', end='')
    print()
    return trace


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('prefix', help='log filename prefix before -zN')
    parser.add_argument('--reference', help='second prefix for deterministic trace comparison')
    parser.add_argument('--ticks', type=int, default=1200)
    parser.add_argument('--service-cadence', action='store_true')
    args = parser.parse_args()
    mismatches = []
    checked_services = 0
    for zone in range(2, 22):
        trace = audit(args.prefix, zone, args.ticks)
        if args.service_cadence:
            from audit_source_queue import check_services
            checked, wrong, _ = check_services(Path(f'{args.prefix}-z{zone}'), trace, args.ticks)
            assert not wrong, (zone, wrong)
            checked_services += checked
        if args.reference:
            other = Path(f'{args.reference}-z{zone}').with_suffix('.trace').read_bytes()
            assert len(other) == len(trace), zone
            if other != trace:
                index = next(i for i, (a, b) in enumerate(zip(other, trace)) if a != b)
                mismatches.append((zone, index // RECORD_SIZE + 1, index % RECORD_SIZE))
    if args.service_cadence:
        print(checked_services, 'general-mode boundaries with one source service')
    if args.reference:
        print('trace mismatches (zone, tick, offset):', mismatches)
    return bool(mismatches)


if __name__ == '__main__':
    raise SystemExit(main())
