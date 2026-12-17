"""Audit actual zone-1 captures; GNG09B reference route, no gameplay patch.
Usage: test_actor11.py SMS MSX_ROM trace_prefix SMS_trace
"""
from collections import Counter
from pathlib import Path
import hashlib
import sys

sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
sys.path.insert(0,str(Path(__file__).resolve().parents[2]))
from atlas import atlas


def entries(data, stride, stop):
    for i in range(0,len(data),stride):
        if data[i] == stop:
            break
        yield tuple(data[i:i+stride])


def audit(sms, cart, prefix, reference):
    assert hashlib.sha256(sms).hexdigest() == '19b2d692a9a57aac3ab465a352c5e7d7f4b0f08a7ffaa27cc716c644876c58fb'
    for bank,start,end in ((3,0x9b00,0x9c25),(1,0x5b8d,0x5bdf),(3,0xa0f4,0xa112),(0,0x11fd,0x12b8)):
        off = bank*16384+start-(0x8000 if bank>=2 else 0x4000 if bank==1 else 0)
        target = off+(0x40000 if bank==0 else 0)
        assert sms[off:off+end-start] == cart[target:target+end-start]
    trace = Path(prefix+'.trace').read_bytes()
    assert len(trace) == 1153000 and len(reference) == 80*1153
    assert trace[:len(reference)] == reference
    phases = Counter()
    for i in range(0,len(trace),1153):
        state = trace[i+1:i+1153]
        for off in range(0x1c0,0x480,64):
            b = state[off:off+64]
            if b[0] == 0x11:
                phases[(b[1]&7,b[0x12],b[0x13],int.from_bytes(b[3:5],'little'))] += 1
    assert {k[3] for k in phases if k[3]} == {0xa0f4,0xa0fa,0xa100,0xa106,0xa10c}
    print('actor11 phase counts:',sorted(phases.items()))
    publications = slots = 0
    for line in Path(prefix+'.lengths').read_text().splitlines():
        t,n,active,hexsat = line.split()
        n = int(n)
        sat = bytes.fromhex(hexsat)
        assert active == '1' and n%4 == 0 and n<=128
        assert all(sat[i] != 216 for i in range(0,n,4)), (t,'early terminator')
        assert n==128 or sat[n]==216, (t,'missing terminator')
        publications += 1
        slots += n//4
    assert (publications,slots) == (482,4097)
    source = atlas(sms,1)
    lines = {int(x.split()[0]):x.split() for x in Path(prefix+'.actors').read_text().splitlines()}
    pixels = 0
    for t in (57,65,71,106,235):
        frame = Path(f'{prefix}-frame-{t}.bin').read_bytes()
        assert len(frame)==131488
        st,vram = frame[:160],frame[416:]
        assert vram[0x1e000:0x1f000] == source
        page = st[1]
        l = lines[t]
        dx = int(l[2])-8
        pre,post = (list(entries(bytes.fromhex(l[i]),3,208)) for i in (4,5))
        for y,x,k in pre:
            if not 132<=k<172 or (y,x,k) in post:
                continue
            tile = (k-120)//2
            xx,yy = (x+dx)%256,y+1
            assert xx<=248 and yy<=176
            for r in range(16):
                for col in range(8):
                    p = source[(16*(tile//32)+r)*128+tile%32*4+col//2]
                    p = p>>(4 if col%2==0 else 0)&15
                    if not p:
                        continue
                    q = vram[page*32768+(yy+r)*128+(xx+col)//2]
                    q = q>>(4 if (xx+col)%2==0 else 0)&15
                    assert p==q,(t,k,r,col,p,q)
                    pixels+=1
    assert pixels==941,pixels
    print('PASS:',len(reference),'source simulation bytes;',publications,'publications;',slots,'active SAT entries;',pixels,'bitmap ink pixels')


if __name__ == '__main__':
    sms,cart,prefix,ref = sys.argv[1:]
    audit(Path(sms).read_bytes(),Path(cart).read_bytes(),prefix,Path(ref).read_bytes())
