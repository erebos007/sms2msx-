"""Audit elapsed emulated time, separate from SAT publication counts.
Usage: test_cadence.py EVIDENCE_DIR
All inputs are text captures, no ROM needed for audit.
"""
from bisect import bisect_left
from pathlib import Path
import sys


def rows(path):
    return [line.split() for line in path.read_text().splitlines()]


def audit(prefix, expected_ticks=800):
    a = rows(Path(str(prefix)+'.ticks'))
    p = rows(Path(str(prefix)+'.present'))
    assert len(a) == expected_ticks and p
    assert [int(r[0]) for r in a] == list(range(1,expected_ticks+1))
    assert all((int(y[2])-int(x[2]))%256 == 1 for x,y in zip(a,a[1:]))
    t = [float(r[1]) for r in a]
    duration = t[-1]-t[0]
    pub = [float(r[1]) for r in p]
    assert all(x < y for x,y in zip(t,t[1:]))
    assert all(x < y for x,y in zip(pub,pub[1:]))
    assert t[0] <= pub[0] <= pub[-1] <= t[-1]
    worst = min(bisect_left(t,x+1)-i for i,x in enumerate(t) if x+1 <= t[-1])
    gap = max(y-x for x,y in zip(pub,pub[1:]))
    state = [tuple(r[i] for i in (2,6,7,8,9)) for r in a]
    return (duration,(len(a)-1)/duration,worst,len(p)/duration,gap*1000),state


def main(w):
    for z in (0,1):
        _,base = audit(w/f'c5z{z}')
        print('zone',z,'cap/debt, seconds, ticks/s, min 1s, SAT/s, max SAT gap ms')
        for c,d in [(n,6) for n in (0,2,3,4,5,6)] + [(n,d) for n in (5,6) for d in (8,12,16)]:
            name = f'c{c}z{z}' if d == 6 else f'c{c}d{d}z{z}'
            stats,state = audit(w/name)
            assert state == base,(name,'sampled state mismatch')
            print(c,d,*(round(x,3) for x in stats))
    source=rows(w/'sms-cadence-detail.txt')
    assert int(source[-1][0])==120 and (int(source[-1][1])-int(source[0][1]))%256==119
    assert int(source[0][4])==128
    source_frame=next(int(r[0]) for r in source if int(r[4])>=200)
    assert source_frame==66
    print('SMS crossing: frame',source_frame,'nominal seconds',source_frame/60)
    for name in ('cap0','cap5','cap6','cap6d12'):
        prefix=w/f'walk-{name}'
        audit(prefix,120)
        a=rows(Path(str(prefix)+'.ticks'))
        assert int(a[0][6])==128
        r=next(r for r in a if int(r[6])>=200)
        assert int(r[0])-1==65
        print(name,'crossing seconds',round(float(r[1])-float(a[0][1]),4))
    print('PASS: all sampled state sequences and timing capture invariants')


if __name__=='__main__':
    main(Path(sys.argv[1]))
