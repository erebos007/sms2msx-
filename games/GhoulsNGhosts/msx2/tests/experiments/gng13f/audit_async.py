"""Audit GNG13F experimental captures. Run with the GNG msx2/tests on PYTHONPATH.
Usage: audit_async.py GNG11B_ROM GNG13E_ROM SMS BASE13E_CAPTURE_PREFIX_DIR EVIDENCE
No test proves visual coherence of mixed-age bitmap and SAT layers.
"""
from bisect import bisect_left
from collections import Counter, deque
from pathlib import Path
import hashlib
import sys
from test_r18_guard import audit
from test_published_cursor import rebase
from test_adaptive_scroll import check_stripes
from test_plant_rows import audit as plants, expected_pixels, read_pixel
from wide import patterns


def fifo(path):
    stats=Counter(); q=deque(); active=deferred=False
    for line in path.read_text().splitlines():
        kind,*r=line.split(); stats[kind]+=1
        if kind=='begin':
            assert not active and not q; active=True
        elif kind=='enqueue':
            assert active; q.append(r[2])
        elif kind=='issue':
            assert active and r[1]=='0' and q.popleft()==r[2]
        elif kind=='deferred':
            assert active and len(q)==1 and not deferred; deferred=True
        elif kind=='tail':
            assert active and deferred; deferred=False
        elif kind=='end':
            assert active and not q and not deferred; active=False
        else:
            raise AssertionError(line)
    assert not active and not q
    return stats


def hidden(path,zone):
    stats=Counter(); pending=False; issued=0; elapsed=[]
    for line in path.read_text().splitlines():
        kind,*r=line.split();stats[kind]+=1
        if kind=='begin':
            assert not pending; pending=True; issued=0; start=float(r[1])
        elif kind=='issue':
            assert pending and r[1]=='0';issued+=1
        elif kind=='finish':
            assert pending and int(r[2])==issued;pending=False
            stats['verified_bytes']+=int(r[-1]);stats['logic_intervals']+=int(r[3])
            elapsed.append(1000*(float(r[1])-start))
        elif kind=='filter':
            assert pending
            t,corr,ix,ix2,sp,sp2,src,dst=r
            # Log subtracts 4 bytes; painter trampoline unwinds 6 in total.
            assert ix==ix2 and int(sp2)==int(sp)+2
            a,b=bytes.fromhex(src),bytes.fromhex(dst);out=bytearray();used=0
            for i in range(0,192,3):
                y,x,k=a[i:i+3]
                if y==208:break
                hide=False
                if y<177:
                    if 44<=k<60:hide=x==248 or (x==24 and y<80)
                    elif 120<=k<(210 if zone==1 else 248):
                        xc=(x+int(corr)-8)%256
                        if xc<247 or x<16:
                            if xc>=247 and ((-xc)&255)>=8:hide=True
                            elif used<16:used+=1;hide=True
                if not hide:out.extend((y,x,k))
            out.append(208);assert bytes(out)==b[:len(out)]
        elif kind in ('skip','live','layered'):
            assert pending
        else:
            raise AssertionError(line)
    assert not pending
    print(path.name,dict(stats),'max transaction ms',round(max(elapsed,default=0),3))
    return stats


def cadence(prefix):
    r=[l.split() for l in Path(str(prefix)+'.cache').read_text().splitlines()]
    t=[float(x[1]) for x in r if x[0]!='present'];p=[float(x[2]) for x in r if x[0]=='present']
    assert len(t)==800 and len(p)>1
    assert all(a<b for a,b in zip(t,t[1:])) and all(a<b for a,b in zip(p,p[1:]))
    d=t[-1]-t[0]
    print('cadence',prefix.name,*(round(x,3) for x in (799/d,min(bisect_left(t,x+1)-i for i,x in enumerate(t) if x+1<=t[-1]),len(p)/d,1000*max(b-a for a,b in zip(p,p[1:])))))


def partial_plants(prefix,source):
    # Known producer from this one route. Anchor each row to the front origin
    # and clip to the intersection; this is not a general circular PNT decoder.
    final={};bad=0;checked=0
    for f in sorted(prefix.parent.glob(prefix.name+'-row-*.bin')):
        d=f.read_bytes();e,s,scroll,v=d[:12],d[12:36],d[36],d[37:]
        start,exp=expected_pixels(source,e,scroll);o=int.from_bytes(s[1:3],'little');world=o+(start-o)%256
        for (x,y),ink in exp.items():final[(world+x-start,y)]=ink
        previous=o-16 # This known route moves right; cached previous page.
        for pg,origin in ((s[0],o),(s[0]^1,int.from_bytes(s[3:5],'little') if s[8] else previous)):
            want={(world+x-start-origin,y):ink for (x,y),ink in exp.items() if 0<=world+x-start-origin<256}
            n=sum(read_pixel(v,pg,x,y)!=ink for (x,y),ink in want.items());bad+=n;checked+=len(want)
            print(f.name,pg,origin,len(want),n)
    assert len(final)==640
    for f in sorted(prefix.parent.glob(prefix.name+'-persist-*.bin')):
        d=f.read_bytes();s,ov,backup,v=d[:24],d[57:121],d[121:2169],bytearray(d[2169:]);pg,o=s[0],int.from_bytes(s[1:3],'little')
        for j in reversed(range(ov[0])):
            x,y=ov[32+2*j:34+2*j]
            for row in range(16):
                a=(pg-2)*32768+(y+row)*128+x//2;b=row*128+8*j;v[a:a+5]=backup[b:b+5]
        assert all(0<=x-o<256 for x,y in final)
        assert not any(read_pixel(v,pg,x-o,y)!=ink for (x,y),ink in final.items())
    print('KNOWN FAILURE: transient visible/cached partial rows',bad,'/',checked,'pixels; all four later origins exact')
    assert (bad,checked)==(240,2176)


def pause(path):
    r=[l.split() for l in path.read_text().splitlines()]
    assert [x[0] for x in r]==['trigger','paused1','paused2','resumed1','resumed2','done']
    a,b,c,d,e,f=r
    assert tuple(map(int,a[3:7]))==(0,1,4,1)
    assert all(tuple(map(int,x[3:9]))==(128,0,0,0,0,4) for x in (b,c))
    assert b[10:12]==c[10:12] and b[1]==c[1]
    assert int(d[3])==int(e[3])==int(f[3])==0 and int(f[4])==1 and int(f[1])>int(a[1])
    print('PASS pending pause',path.name)


def main(base11,base13,sms,base_dir,w):
    assert hashlib.sha256(base11.read_bytes()).hexdigest()=='9d40cc3abdba157b9440e70ee12a257789d4e318931d3fb2d94dfcb22f6da4ff'
    assert hashlib.sha256(base13.read_bytes()).hexdigest()=='c14ffeb3897f662fb287192c11ec0edb65ae3713320cfe2698a23ebb55e02463'
    total=Counter()
    for path in sorted(w.glob('*.fifo')):total.update(fifo(path))
    assert total==Counter(begin=2320,end=2320,enqueue=8366,issue=8366,deferred=343,tail=343)
    print('PASS FIFO order',dict(total))
    for name in ('hiddenfast','layered-z1'):
        rom=(w/(name+'.rom')).read_bytes()
        for z in (0,1):
            p=w/f'{name}-{z}';s=audit(rom,str(p));assert s['busy']==0 and s['max_jump']<=2
            rebase(str(p));check_stripes(str(p));cadence(p)
            assert p.with_suffix('.trace').read_bytes()==(base_dir/f'qual-{z}.trace').read_bytes()
            hidden(p.with_suffix('.hidden'),z)
        pause(w/f'pause-{name}.log')
    src=patterns(sms.read_bytes(),0)
    assert plants(str(w/'plant-layered-z1'),src)==(0,2304,[0]*4)
    partial_plants(w/'plant-hiddenfast',src)
    for n in ('hiddenfast','layered-z1'):
        assert (w/f'plant-{n}.trace').read_bytes()==(base_dir/'plant.trace').read_bytes()
    print('PASS capture invariants, with documented transient plant regression; no candidate promoted')

if __name__=='__main__':main(*map(Path,sys.argv[1:]))
