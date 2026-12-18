"""Audit no-cache experimental ROM and cache_route.tcl captures.
Usage: audit_page1.py BASE_ROM NOCACHE_ROM CAPTURE_DIR
The sentinel checks run inside the capture script. Sampled freedom of page 1
is not an exhaustive audit of every VDP access or game mode.
"""
from pathlib import Path
from statistics import median, mean
import hashlib
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from check_bitmap import check_capture,CAPTURE_SIZE


def audit(base, candidate, folder):
    assert hashlib.sha256(base).hexdigest()=='9d40cc3abdba157b9440e70ee12a257789d4e318931d3fb2d94dfcb22f6da4ff'
    assert hashlib.sha256(candidate).hexdigest()=='12d00140c635d83d1b6d71f5dd4ea15ef00fa27549049ddef6f8d0c15ecf0366'
    for z in (0,1):
        for name,cart in (('base',base),('nocache',candidate)):
            p=folder/f'{name}-{z}'
            rows=[l.split() for l in p.with_suffix('.cache').read_text().splitlines()]
            ticks=[r for r in rows if r[0]!='present']
            pub=[float(r[2]) for r in rows if r[0]=='present']
            assert len(ticks)==800 and [int(r[0]) for r in ticks]==list(range(1,801))
            t=[float(r[1]) for r in ticks];duration=t[-1]-t[0]
            assert all(a<b for a,b in zip(t,t[1:]))
            assert all(a<b for a,b in zip(pub,pub[1:]))
            assert len(pub)>0 and t[0]<=pub[0]<=pub[-1]<=t[-1]
            assert p.with_suffix('.trace').read_bytes()==(folder/f'base-{z}.trace').read_bytes()
            assert len(p.with_suffix('.trace').read_bytes())==800*1153
            hits=int(ticks[-1][2]);assert hits==((40,19)[z] if name=='base' else 0)
            if name=='nocache':assert all(int(r[3])==0 for r in ticks)
            writes=[l.split() for l in p.read_text().splitlines()]
            assert writes and all(int(r[1])==0 for r in writes)
            c=[l.split() for l in p.with_suffix('.camera').read_text().splitlines()]
            origins=[int(r[4]) for r in c]
            shown=[x+((int(r[5])+8)%16-8) for r,x in zip(c,origins)]
            err=[abs(int(r[2])-x) for r,x in zip(c,shown)]
            flips=sum(a!=b for a,b in zip(origins,origins[1:]));assert flips==(53,24)[z]
            assert max(abs(a-b) for a,b in zip(shown,shown[1:]))<=2
            data=p.with_suffix('.pages').read_bytes();assert len(data)==(flips+1)*CAPTURE_SIZE
            for i in range(0,len(data),CAPTURE_SIZE):check_capture(cart,data[i:i+CAPTURE_SIZE])
            print(z,name,'ticks/s',round(799/duration,3),'SAT/s',round(len(pub)/duration,3),
                  'gap ms',round(1000*max(b-a for a,b in zip(pub,pub[1:])),3),
                  'cache hits',hits,'pages',flips+1,'camera error',round(mean(err),3),max(err))
            if name=='base':
                changes=[float(c[0][1])]+[float(y[1]) for x,y in zip(c,c[1:]) if x[4]!=y[4]]
                dwell=[1000*(b-a) for a,b in zip(changes,changes[1:])]
                print('baseline origin dwell min/median ms',round(min(dwell),3),round(median(dwell),3),
                      'intervals <217ms / <434ms',sum(v<217 for v in dwell),sum(v<434 for v in dwell),'of',len(dwell))
    print('PASS: 158 page captures and 2 x 922400 matched simulation bytes; CE safe in tested route.')


if __name__=='__main__':
    audit(Path(sys.argv[1]).read_bytes(),Path(sys.argv[2]).read_bytes(),Path(sys.argv[3]))
