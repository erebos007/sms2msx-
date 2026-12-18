"""Compare safe fixed and variable HMMM schedules on the same captured route.
Usage: test_scroll_profile.py fixed.rom fixed_prefix variable.rom variable_prefix
Both captures must include pages and traces from r18_route.tcl.
"""
from pathlib import Path
import sys
from test_r18_guard import audit


def main(old, base, new, candidate):
    a = audit(Path(old).read_bytes(), base)
    b = audit(Path(new).read_bytes(), candidate)
    assert a['busy'] == b['busy'] == 0
    assert a['flips'] == b['flips'] and a['left_flips'] == b['left_flips']
    trace = Path(base + '.trace').read_bytes()
    assert len(trace) == 800 * 1153 and trace == Path(candidate + '.trace').read_bytes()
    assert b['jumps_gt2'] < a['jumps_gt2'] and b['repeats'] < a['repeats']
    assert b['max_jump'] < a['max_jump'] and b['avg_error'] <= a['avg_error']
    print('PASS: fewer repeats and large jumps; CE safe, verified pages and identical simulation')
    print('Worst camera error:', a['max_error'], '->', b['max_error'])


if __name__ == '__main__':
    main(*sys.argv[1:])
