"""Audit real partial-row mutation and persistence on GNG13G captures.
Usage: audit_plant_clip.py SMS EVIDENCE_DIR BASE13E_TRACE
Requires existing msx2/tests and GhoulsNGhosts on PYTHONPATH.
The producer anchor is qualified only for the captured route.
"""
from pathlib import Path
import hashlib
import sys
from test_plant_rows import audit, expected_pixels, read_pixel
from wide import patterns


def partial(prefix,source):
    p=Path(prefix)
    anchors={int(a[0]):int.from_bytes(bytes.fromhex(a[1]),'little') for a in map(str.split,p.with_suffix('.anchors').read_text().splitlines())}
    bad=total=0;final={}
    files=sorted(p.parent.glob(p.name+'-row-*.bin'))
    assert len(files)==len(anchors)==6
    for f in files:
        d=f.read_bytes();assert len(d)==65573
        s=d[12:36];t=int(f.stem.split('-')[-1]);start,exp=expected_pixels(source,d[:12],d[36])
        c=anchors[t]&~7;world=c+(start-c)%256
        o=int.from_bytes(s[1:3],'little')
        if s[8]:
            target=int.from_bytes(s[3:5],'little')
        else:
            delta=(s[23]-o)%256
            assert delta in (16,240)
            target=o+(delta if delta<128 else delta-256)
        for (x,y),ink in exp.items():final[(world+x-start,y)]=ink
        for pg,origin in [(s[0],o),(s[0]^1,target)]:
            want={(world+x-start-origin,y):ink for (x,y),ink in exp.items() if 0<=world+x-start-origin<256}
            m=sum(read_pixel(d[37:],pg,x,y)!=ink for (x,y),ink in want.items())
            bad+=m;total+=len(want);print(p.name,t,pg,origin,len(want),m)
    assert len(final)==640
    persist=sorted(p.parent.glob(p.name+'-persist-*.bin'));assert len(persist)==4
    for f in persist:
        d=f.read_bytes();assert len(d)==67705
        s,ov,backup,v=d[:24],d[57:121],d[121:2169],bytearray(d[2169:]);pg,o=s[0],int.from_bytes(s[1:3],'little')
        for j in reversed(range(ov[0])):
            x,y=ov[32+2*j:34+2*j]
            for row in range(16):
                a=(pg-2)*32768+(y+row)*128+x//2;b=row*128+8*j
                v[a:a+5]=backup[b:b+5]
        assert all(0<=x-o<256 for x,y in final)
        m=sum(read_pixel(v,pg,x-o,y)!=ink for (x,y),ink in final.items())
        print('persist',p.name,o,len(final),m);assert m==0
    return bad,total


def main(sms,w,trace):
    raw=sms.read_bytes();assert hashlib.sha256(raw).hexdigest()=='19b2d692a9a57aac3ab465a352c5e7d7f4b0f08a7ffaa27cc716c644876c58fb'
    source=patterns(raw,0)
    assert audit(str(w/'clip13e'),source)==(0,2304,[0]*4)
    assert partial(w/'original',source)==(240,2176)
    assert partial(w/'cliphidden',source)==(0,2176)
    for name in ('original','clip13e','cliphidden'):
        assert (w/(name+'.trace')).read_bytes()==trace.read_bytes()
    print('PASS: 240/240 transient pixels corrected; all later origins and simulation traces exact')

if __name__=='__main__':main(*map(Path,sys.argv[1:]))
