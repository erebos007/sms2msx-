"""Check published-origin smoothing and existing SAT rebase on a captured route.
Usage: test_published_cursor.py base.rom base_prefix candidate.rom candidate_prefix
Run published_cursor_route.tcl for both ROMs, with ZONE=0 or 1.
IRQ samples are not a physical frame or visible-pixel proof.
"""
from collections import Counter
from pathlib import Path
import sys
from test_r18_guard import audit
from test_adaptive_scroll import check_stripes


def rebase(prefix):
    shifts = Counter()
    slots = wraps = 0
    for line in Path(prefix+'.rebase').read_text().splitlines():
        t, old, target, origin, n, before, vram, n2, after, vram2 = line.split()
        t, old, target, origin, n, n2 = map(int,(t,old,target,origin,n,n2))
        before,vram,after,vram2 = map(bytes.fromhex,(before,vram,after,vram2))
        assert origin == target and n == n2 and 0 <= n <= 128 and n % 4 == 0
        delta = (old-target+128)%256-128
        assert delta in (-16,16)
        shifts[delta] += 1
        assert before[:n] == vram[:n], (t,'shadow before')
        assert all(before[i] != 216 for i in range(0,n,4))
        expected = bytearray(before[:n])
        for i in range(1,n,4):
            x = expected[i]+delta
            wraps += not 0 <= x <= 255
            expected[i] = x%256
        assert after[:n] == vram2[:n] == expected, (t,'rebase mismatch')
        assert n == 128 or vram2[n] == 216
        slots += n//4
    print(prefix, 'SAT rebase:', dict(shifts), 'slots',slots,'X wraps',wraps)
    return shifts,slots,wraps


def main(old,base,new,candidate):
    a = audit(Path(old).read_bytes(),base)
    b = audit(Path(new).read_bytes(),candidate)
    assert a['busy'] == b['busy'] == 0
    assert (a['flips'],a['left_flips']) == (b['flips'],b['left_flips'])
    assert a['jumps_gt2'] > 0 and b['jumps_gt2'] == 0
    assert b['max_jump'] <= 2 and b['repeats'] < a['repeats']
    assert b['max_error'] <= a['max_error'] and b['avg_error'] <= a['avg_error'] + .25
    trace = Path(base+'.trace').read_bytes()
    assert len(trace) == 800*1153 and trace == Path(candidate+'.trace').read_bytes()
    ar,_,_ = rebase(base)
    br,_,_ = rebase(candidate)
    assert ar == br == Counter({-16:b['flips']-b['left_flips'],16:b['left_flips']})
    check_stripes(candidate)
    print('PASS: bounded published steps, valid SAT rebases, identical simulation',len(trace))


if __name__ == '__main__':
    main(*sys.argv[1:])
