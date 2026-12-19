"""Reproducible keyboard-only combat regression for verified GNG14L routes."""
import argparse
import os
from pathlib import Path
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[6]
sys.path.insert(0, str(ROOT / 'tests/framework'))
from openmsx_session import run_openmsx

ROUTES = {
    (2, False): (20, 32, [(555, 2, 17), (1027, 17, 3)]),
    (5, False): (32, 96, [(1558, 5, 18), (2271, 18, 6)]),
    (5, True): (40, 80, [(1516, 5, 18), (2095, 18, 6)]),
}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('rom', type=Path)
    parser.add_argument('zone', type=int, choices=(2, 5))
    parser.add_argument('log', type=Path)
    parser.add_argument('--standard', action='store_true')
    args = parser.parse_args()
    reach, jump, expected = ROUTES[(args.zone, args.standard)]
    log = args.log.resolve()
    if log.exists():
        raise ValueError(f'not overwriting {log}')
    for key in ('BASE_ROM', 'FOLLOW', 'MAX_TICKS', 'REACH', 'JUMP_PERIOD'):
        os.environ.pop(key, None)
    os.environ.update(ZONE=str(args.zone), REACH=str(reach), JUMP_PERIOD=str(jump),
                      FOLLOW='1', LOG=str(log))
    if args.standard:
        os.environ['BASE_ROM'] = '1'
    with tempfile.TemporaryDirectory() as work:
        run_openmsx(Path(work), args.rom.resolve(),
                    Path(__file__).with_name('dev_boss_combat_route.tcl').resolve(), 'ASCII8')
    lines = log.read_text().splitlines()
    actual = [tuple(map(int, row.split()[1:])) for row in lines if row.startswith('transition ')]
    if not any(row.startswith('actors ') and '{4b ' in row for row in lines):
        raise AssertionError('no boss victory actor observed')
    if actual != expected:
        raise AssertionError((expected, actual))
    print('PASS', args.zone, 'standard' if args.standard else 'DEV', actual)


if __name__ == '__main__':
    main()
