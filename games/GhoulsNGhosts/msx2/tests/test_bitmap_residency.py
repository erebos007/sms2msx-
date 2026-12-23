"""Audit GNG13E: fast-path filter, ABI, pages, pacing and simulation.
Usage: test_bitmap_residency.py BASE_ROM CANDIDATE_ROM BASE_DIR CAPTURE_DIR
Base captures base-{0,1}, candidate qual-{0,1} (residency_route.tcl).
"""
from bisect import bisect_left
from collections import Counter
from pathlib import Path
import hashlib
import sys
from test_r18_guard import audit
from test_published_cursor import rebase
from test_adaptive_scroll import check_stripes


def oracle(prefix, zone):
    stats = Counter()
    for line in Path(prefix+'.oracle').read_text().splitlines():
        tick,ce,sp,sp2,ix,ix2,ids,src,dst = line.split()
        assert sp == sp2 and ix == ix2, (tick,'ABI')
        ids,src,dst = map(bytes.fromhex,(ids,src,dst))
        assert len(ids)==6 and len(src)==len(dst)==192
        out = bytearray()
        removed = 0
        for i in range(0,192,3):
            y,x,k = src[i:i+3]
            if y == 208:
                out.append(208)
                break
            assert y>=177 or k<120 or k>=(248 if zone==0 else 210), (tick,y,x,k)
            h = None
            if y<177 and 44<=k<60:
                if x==24 and y//16<5:
                    h=y//16
                elif x==248:
                    h=5
            if h is None:
                out.extend((y,x,k))
            else:
                assert ids[h]==k
                removed+=1
        assert out and out[-1]==208 and removed<=6 and dst[:len(out)]==out, (tick,'filter')
        stats.update(hits=1,busy=int(ce),removed=removed,bytes=len(out))
    print(prefix,dict(stats))
    return stats


def cadence(prefix):
    rows=[r.split() for r in Path(prefix+'.cache').read_text().splitlines()]
    ticks=[r for r in rows if r[0]!='present']
    assert len(ticks)==800 and [int(r[0]) for r in ticks]==list(range(1,801))
    t=[float(r[1]) for r in ticks]
    p=[float(r[2]) for r in rows if r[0]=='present']
    assert all(a<b for a,b in zip(t,t[1:])) and all(a<b for a,b in zip(p,p[1:]))
    assert t[0]<=p[0]<=p[-1]<=t[-1]
    elapsed=t[-1]-t[0]
    result=(799/elapsed,min(bisect_left(t,x+1)-i for i,x in enumerate(t) if x+1<=t[-1]),len(p)/elapsed,1000*max(b-a for a,b in zip(p,p[1:])))
    print(prefix,'ticks/s, min1s, SAT/s, max SAT gap ms',*(round(x,3) for x in result))
    return result


def main(base, candidate, base_dir, folder):
    base,candidate=Path(base).read_bytes(),Path(candidate).read_bytes()
    assert hashlib.sha256(base).hexdigest()=='9d40cc3abdba157b9440e70ee12a257789d4e318931d3fb2d94dfcb22f6da4ff'
    assert hashlib.sha256(candidate).hexdigest()=='c14ffeb3897f662fb287192c11ec0edb65ae3713320cfe2698a23ebb55e02463'
    total=Counter()
    for z in (0,1):
        a,b=str(Path(base_dir)/f'base-{z}'),str(Path(folder)/f'qual-{z}')
        x,y=audit(base,a),audit(candidate,b)
        assert x['busy']==y['busy']==0 and y['max_jump']<=2
        assert (x['flips'],x['left_flips'])==(y['flips'],y['left_flips'])
        assert len(Path(a+'.trace').read_bytes())==800*1153
        assert Path(a+'.trace').read_bytes()==Path(b+'.trace').read_bytes()
        ar,_,_=rebase(a);br,_,_=rebase(b)
        assert ar==br==Counter({-16:y['flips']-y['left_flips'],16:y['left_flips']})
        check_stripes(b)
        ca,cb=cadence(a),cadence(b)
        assert cb[0]>ca[0]
        total.update(oracle(b,z))
    assert total==Counter(hits=241,busy=108,removed=1426,bytes=6562)
    print('PASS: 241 filter/ABI checks, 79 candidate pages, 1600 ticks exact; candidate tradeoffs remain.')


if __name__=='__main__':
    main(*sys.argv[1:])
