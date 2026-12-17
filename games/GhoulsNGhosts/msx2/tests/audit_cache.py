"""Audit the GNG12D captures; cache hits are checked by the debugger oracle.
Usage: audit_cache.py CAPTURE_DIR BASE_CAPTURE_DIR
"""
from bisect import bisect_left
from collections import Counter
from pathlib import Path
import sys

EXPECTED = {'cache': (77,111), 'fast': (94,114), 'pair': (94,92), 'narrow': (114,213)}


def rows(prefix, ext):
    return [r.split() for r in Path(str(prefix)+ext).read_text().splitlines()]


def audit(prefix):
    tick = rows(prefix,'.ticks')
    assert len(tick)==800 and [int(r[0]) for r in tick]==list(range(1,801))
    assert all((int(y[2])-int(x[2]))%256==1 for x,y in zip(tick,tick[1:]))
    ts=[float(r[1]) for r in tick]
    pub=[float(r[1]) for r in rows(prefix,'.present')]
    assert all(x<y for x,y in zip(ts,ts[1:])) and all(x<y for x,y in zip(pub,pub[1:]))
    elapsed=ts[-1]-ts[0]
    worst=min(bisect_left(ts,t+1)-i for i,t in enumerate(ts) if t+1<=ts[-1])
    state=[tuple(r[i] for i in (2,6,7,8,9)) for r in tick]
    print(prefix.name, 'ticks/s', round(799/elapsed,3), 'min1s',worst,
          'SAT/s', round(len(pub)/elapsed,3))
    return state


def main(w,b):
    total=Counter()
    for z in (0,1):
        base=audit(b/f'base-{z}')
        for name, counts in EXPECTED.items():
            prefix=w/f'{name}-{z}'
            assert audit(prefix)==base, (name,z,'sampled state')
            hits=rows(prefix,'.hits')
            assert len(hits)==counts[z]
            assert all(len(r)==3 and 0<=int(r[1])<16 and r[2]=='1' for r in hits)
            total[name]+=len(hits)
        packed=rows(w/f'narrow-{z}', '.packed')
        assert len(packed)==(75,79)[z]
        assert all(int(r[1])==0x4000 and 0<int(r[2])<=896 and int(r[2])%4==0 for r in packed)
        print('packed transfers:',len(packed),'largest SMS byte count',max(int(r[2]) for r in packed))
    print('PASS: observed cache hits',dict(total),'sum',sum(total.values()))
    print('Sampled-state/oracle qualification only; not full VRAM or runtime safety proof.')


if __name__=='__main__':
    main(Path(sys.argv[1]),Path(sys.argv[2]))
