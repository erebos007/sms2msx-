"""SCREEN5 transactional composition; independent of game assets and ROMs.
A real S0 VBlank paces the synthetic logic; no CPU/VDP reentrancy.
Run from repository root with activated DevEnv or use --captures DIR.
"""
from collections import Counter
from pathlib import Path
import os
import re
import shutil
import struct
import subprocess
import sys
import tempfile
from openmsx_session import run_openmsx

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
SIZE = 24576 + 5


def expected(t):
    pixels = bytearray([0x22])*24576
    if not t:
        return bytes(pixels)
    def pixel(x,y,c):
        i = 128*y+x//2
        pixels[i] = (pixels[i]&0xf0)|c if x%2 else (pixels[i]&15)|(c<<4)
    colour = 9 + (t//8)%2
    for y in range(80,96):
        for x in range(96,128):
            pixel(x,y,colour)
    for y in range(144,160):
        for x in range(16,32):
            pixel(x,y,colour)
    for y in range(32):
        for x in range(32):
            if (x+y)%5:
                pixel(32+t+x,72+y,4)
    return bytes(pixels)


def audit(folder):
    results = {}
    for kind in ("strip", "dirty"):
        for hz in (50,60):
            p = folder/f'transaction-{kind}-{hz}'
            rows = [s.split() for s in p.with_suffix('.log').read_text().splitlines()]
            frames = p.with_suffix('.pages').read_bytes()
            assert len(frames) == 120*SIZE
            counts = Counter()
            pending = None
            old_x = {2:32, 3:32}
            erase_x = 32
            issue = 0
            shown = 0
            front = 2
            now = 0
            times = []
            latencies = []
            visible_age = []
            for label,*r in rows:
                counts[label] += 1
                if label == 'tick':
                    t,time,ce,state,pg,r2,r5,r18 = r
                    now += 1
                    assert int(t) == now
                    times.append(float(time))
                    counts['tick_busy'] += int(ce)
                    assert tuple(map(int,(pg,r2,r5,r18))) == (front,front*32+31,0x37+8*(front&1),shown%16)
                elif label == 'staged':
                    t,rev,pg,x,n,r2,r5,r18 = map(int,r)
                    assert pending is None and t==now and rev==t//8 and pg==front^1 and x==32+t and n==4
                    assert (r2,r5,r18)==(front*32+31,0x37+8*(front&1),shown%16)
                    pending = t
                    erase_x=old_x[pg]&0xfe
                    old_x[pg]=x
                    issue = 0
                elif label == 'issue':
                    t,ce,r2 = map(int,r[:3])
                    assert t==pending and not ce and r2==front*32+31
                    pg=front^1
                    color=9+(t//8)%2
                    restore=(erase_x,328,erase_x,pg*256+72,34,32,0,0,0xd0) if kind=="dirty" else (0,320,0,pg*256+64,256,64,0,0,0xd0)
                    descs=[restore,
                           (0,0,96,pg*256+80,32,16,color,0,0x80),
                           (0,192,32+t,pg*256+72,32,32,0,0,0x98),
                           (0,0,16,pg*256+144,16,16,color,0,0x80)]
                    assert bytes.fromhex(r[3]) == struct.pack('<6H3B',*descs[issue])
                    issue+=1
                elif label == 'commit':
                    t,snap,rev,old,pg,x,ce,n,r2,r5,r18 = map(int,r[:-1])
                    assert t==now and snap==pending and rev==old==t//8==snap//8
                    assert issue==4 and not ce and not n and pg==front^1 and x==32+snap
                    assert (r2,r5,r18)==(front*32+31,0x37+8*(front&1),shown%16)
                    assert 0<=float(r[-1])-times[-1]<0.001
                    shown=snap
                    front=pg
                    pending=None
                    latencies.append(t-snap)
                elif label == 'stale':
                    t,snap,rev,old,ce,n=map(int,r)
                    assert t==now and snap==pending and rev==t//8 and old==snap//8 and rev!=old
                    assert issue==4 and not ce and not n
                    pending=None
                elif label == 'shown':
                    t,snap,pg,r2,r5,r18,commits,discards=map(int,r)
                    assert t==now and snap==shown and pg==front
                    assert (r2,r5,r18)==(front*32+31,0x37+8*(front&1),shown%16)
                    assert commits==counts['commit'] and discards==counts['stale']
                    buf=frames[(t-1)*SIZE:t*SIZE]
                    assert buf[:-5]==expected(shown),(hz,t,shown,'visible bitmap mismatch')
                    if shown:
                        assert buf[-5:]==bytes([79,32+shown,0,0,216]),(hz,t,'SAT mismatch')
                    else:
                        assert buf[-5]==216
                    visible_age.append(t-shown)
                elif label == 'done':
                    status,t,commits,discards,state,n,ce=map(int,r)
                    assert (status,t,state,n,ce)==(90,120,0,0,0)
                    assert commits==counts['commit'] and discards==counts['stale'] and pending is None
                else:
                    raise AssertionError(label)
            assert counts['tick']==counts['shown']==120 and counts['done']==1
            assert counts['issue']==4*counts['staged']
            assert counts['staged']==counts['commit']+counts['stale']
            assert counts['commit']>0 and counts['stale']>0 and counts['tick_busy']>0
            gaps=[b-a for a,b in zip(times[1:],times[2:])]
            assert all(abs(g-1/hz)<0.001 for g in gaps), (hz,max(gaps))
            rate=118/(times[-1]-times[1])
            results[kind,hz] = (counts["commit"],max(visible_age))
            print(kind,hz,dict(counts),f'logic {rate:.3f} Hz, max VBlank interval {1000*max(gaps):.3f} ms,',
                  f'commit latency {min(latencies)}..{max(latencies)} ticks, max visible age {max(visible_age)} ticks')
    for hz in (50,60):
        assert results['dirty',hz][0]>results['strip',hz][0] and results['dirty',hz][1]<=results['strip',hz][1]
    print('PASS: 480 complete visible bitmap/SAT captures; no stale commit, no visible partial frame at sampled ticks.')


def capture(w):
    asm=w/'vdp_transaction_fixture.asm'
    shutil.copyfile(HERE/asm.name,asm)
    labels=dict(TICK='tick',TICK_DONE='tick_done',STAGED='job_staged',ISSUE='vdpq_issue',COMMIT='vdpt_commit_io',STALE='vdpt_stale',HOLD='hold')
    old=dict(os.environ)
    try:
        for kind in ('strip','dirty'):
            args=['z88dk-z80asm','-b','-m']+(['-DDIRTY=1'] if kind=='dirty' else [])
            subprocess.run(args+[str(asm)],cwd=ROOT,check=True)
            syms=dict(re.findall(r'^(\w+)\s*= \$([0-9A-Fa-f]+)',asm.with_suffix('.map').read_text(),re.M))
            os.environ.update({k:'0x'+syms[v] for k,v in labels.items()})
            for hz in (50,60):
                run=w/f'run-{kind}-{hz}';run.mkdir()
                os.environ.update(HZ=str(hz),OUT=str(w/f'transaction-{kind}-{hz}'))
                run_openmsx(run,asm.with_suffix('.bin'),HERE/'vdp_transaction_fixture.tcl')
        audit(w)
    finally:
        os.environ.clear();os.environ.update(old)


def main():
    if len(sys.argv)==3 and sys.argv[1]=='--captures':
        audit(Path(sys.argv[2]))
    elif len(sys.argv)==3 and sys.argv[1]=='--output':
        w=Path(sys.argv[2]).resolve();w.mkdir(parents=True,exist_ok=False)
        capture(w)
    else:
        assert len(sys.argv)==1
        with tempfile.TemporaryDirectory(prefix='sms2msx-transaction-') as name:
            capture(Path(name))


if __name__=='__main__':
    main()
