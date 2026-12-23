"""Audit renderer exploration against GNG11B. Inputs are private text captures.
Usage: test_renderer_experiments.py BASE_CAPTURE_DIR EXPERIMENT_CAPTURE_DIR
"""
from bisect import bisect_left
from collections import Counter
from pathlib import Path
from statistics import mean
import sys


def rows(prefix, ext):
    return [line.split() for line in Path(str(prefix)+ext).read_text().splitlines()]


def audit(prefix):
    ticks=rows(prefix,'.ticks')
    assert len(ticks)==800
    assert [int(r[0]) for r in ticks]==list(range(1,801))
    assert all((int(b[2])-int(a[2]))%256==1 for a,b in zip(ticks,ticks[1:]))
    times=[float(r[1]) for r in ticks]
    assert all(a<b for a,b in zip(times,times[1:]))
    elapsed=times[-1]-times[0]
    worst=min(bisect_left(times,v+1)-i for i,v in enumerate(times) if v+1<=times[-1])
    paint=[float(r[2]) for r in rows(prefix,'.profile') if r[1]=='paint']
    present=rows(prefix,'.present')
    state=[tuple(r[i] for i in (2,6,7,8,9)) for r in ticks]
    return state,(799/elapsed,worst,len(present)/elapsed,mean(paint),max(paint))


def uploads(path):
    stats=Counter()
    for line in path.read_text().splitlines():
        tick,k,slot,ret,mask,ink,old_mask,old_ink=line.split()
        m,i,p,q=map(bytes.fromhex,(mask,ink,old_mask,old_ink))
        assert len(m)==len(i)==len(q)==16 and len(p)==32
        assert 0<=int(slot)<32
        equal_m=m+bytes(16)==p
        equal_i=bytes(v&15 for v in i)==q
        stats.update(calls=1,mask=equal_m,ink=equal_i,both=equal_m and equal_i,
                     redundant_bytes=32*equal_m+16*equal_i)
    return stats


def main(base, exp):
    variants=('selective','busyadmit','nogate','rows','rows-nogate')
    total=Counter()
    for z in (0,1):
        state,baseline=audit(base/f'base-{z}')
        print('zone',z,'ticks/s, min 1s, SAT/s, paint avg/max ms')
        print('base',*(round(v,3) for v in baseline))
        for variant in variants:
            got,stats=audit(exp/f'{variant}-{z}')
            assert got==state,(variant,z,'sampled state mismatch')
            print(variant,*(round(v,3) for v in stats))
        u=uploads(exp/f'uploads-{z}.uploads')
        print('uploads',dict(u))
        total.update(u)
    assert total['calls']==793 and total['redundant_bytes']==19552
    print('TOTAL',dict(total),'fraction',total['redundant_bytes']/(48*total['calls']))
    print('PASS: capture invariants, sampled simulation equality and upload oracle')


if __name__=='__main__':
    main(Path(sys.argv[1]),Path(sys.argv[2]))
