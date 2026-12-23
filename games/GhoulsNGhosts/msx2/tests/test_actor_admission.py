"""Audit the GNG09A 1000-tick route capture; no game state is altered here.
Capture baseline/candidate with actor_admission_route.tcl (ZONE=0, LOG prefix).
The route injects input at the SMS tick hook and forces the starting zone only.
This verifies source masks and SAT admission, not RGB fidelity or pixel occlusion.
"""
from pathlib import Path
import sys


def entries(hex_data, stride, stop):
    data = bytes.fromhex(hex_data)
    for i in range(0, len(data), stride):
        if data[i] == stop:
            break
        yield tuple(data[i:i+stride])


def audit(prefix):
    frames = [line.split() for line in Path(str(prefix)+'.frames').read_text().splitlines()]
    actor = {int(x[0]):x for x in map(str.split, Path(str(prefix)+'.actors').read_text().splitlines())}
    slots = [line.split() for line in Path(str(prefix)+'.slots').read_text().splitlines()]
    exposed = sum(int(x[3]) > 0 for x in frames)
    erased = sum(int(x[3]) > 0 and int(x[4]) == 0 for x in frames)
    fallback = cells = peak = 0
    for t, mode, pose, used, pre, post, dx, dy, sat, sct, patterns in slots:
        if mode != '1':
            continue
        fallback += 1
        attrs = list(entries(sat,4,216))
        assert len(attrs) <= 32
        assert int(used) == 0
        n = max(sum((line-y-1)%256 < 16 for y, *_ in attrs) for line in range(256))
        assert n <= 8, (t,n)
        peak = max(peak,n)
        source = bytes.fromhex(actor[int(t)][6])
        pat = bytes.fromhex(patterns)
        matched = set()
        for y,x,k in entries(post,3,208):
            if y >= 177 or not 120 <= k < 248:
                continue
            mask = source[(k&254)*8:(k&254)*8+16]
            for i,(sy,sx,p,_) in enumerate(attrs):
                if i not in matched and (sy,sx)==((y+(int(dy)&7))%256,(x+int(dx)-8)%256) and pat[p*8:p*8+32] == mask+bytes(16):
                    matched.add(i)
                    break
            else:
                raise AssertionError((t,y,x,k,'actor not in SAT'))
            cells += 1
    return len(slots), exposed, erased, fallback, cells, peak


def main(base, candidate):
    a = audit(base)
    b = audit(candidate)
    reference = Path(str(base)+'.trace').read_bytes()
    assert len(reference) == 1000*1153
    assert reference == Path(str(candidate)+'.trace').read_bytes()
    print('baseline:', a, 'candidate:', b)
    print('publications, prior overlay>0, current overlay=0, adaptive publications, verified cells, peak')
    assert a[3] == 0 and b[3] >= 40 and b[4] >= 40 and b[2] < a[2]
    print('PASS: geometric admission and source masks; identical sampled simulation bytes',len(reference))


if __name__ == '__main__':
    main(*sys.argv[1:])
