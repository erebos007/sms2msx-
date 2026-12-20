import json, random, os
from pathlib import Path
p=Path(__file__).parent
holdout=os.environ.get("PROFILE")=="holdout"
rng=random.Random(0x993804 if holdout else 0x993803)
initial=[bytearray(rng.randrange(256) for _ in range(32)) for _ in range(8)]
src=[bytearray(v) for v in initial]
vram=bytearray(512)
rows=[]
batch=-1
phase=''
renders=0
def op(kind,slot=0,res=0):
    global renders
    if kind==0:
        vram[slot*32:slot*32+32]=src[res];renders+=1
    elif kind==1:
        src[res][0]=(src[res][0]+1)%256
        if not src[res][0]:src[res][1]=(src[res][1]+1)%256
    elif kind==2:
        vram[slot*32:slot*32+32]=bytes([255])*32
    rows.append(dict(phase=phase,batch=batch,op=kind,slot=slot,res=res,expect=vram.hex()))
def start(name,hint=1):
    global batch,phase,renders
    batch+=1;phase=name;renders=0
    op(5,0,hint)
def end():
    assert renders==64,(batch,renders)
    op(4)
def uniform(name,ids,hint=1):
    start(name,hint)
    for r in ids:
        for i in range(16):op(0,i,(i+r)%8)
    end()
if not holdout:
    uniform('cold_start',[0,1,2,3],2)
    for _ in range(3):uniform('cold_start',[0,1,2,4],2)
    # First probe after bypass begins with stale identities from first sample.
    for _ in range(12):uniform('stable',[3,3,3,3])
    for j in range(12):uniform('streaming',[(j*4+k)%8 for k in range(4)],2)
    for j in range(12):uniform('mixed',[(j//2)%8]*4)
    for j in range(8):
        start('mutations')
        for k in range(4):
            op(1,0,(j+k)%8)
            for i in range(16):op(0,i,i%8)
        end()
    for j in range(4):
        start('external')
        for k in range(4):
            op(2,(j+k)%16)
            for i in range(16):op(0,i,i%8)
        end()
    start('wrap')
    for i in range(16):op(0,i,0)
    for _ in range(256):op(1,0,0)
    for k in range(3):
        for i in range(16):op(0,i,0)
    end()
    for j in range(12):
        uniform('alternating',[0,0,0,0] if j%2==0 else [1,2,3,4],1 if j%2==0 else 2)
    for j in range(5):
        start('random')
        for k in range(64):
            n=rng.randrange(100)
            if n<12:op(1,0,rng.randrange(8))
            elif n<16:op(2,rng.randrange(16))
            elif n==16:op(3)
            op(0,rng.randrange(16),rng.randrange(8))
        end()
    uniform('hint_boundary',[5,5,5,5],1)
    uniform('hint_boundary',[6,7,0,1],2)
    uniform('hint_boundary',[5,5,5,5],1)
else:
    # Independent seeded producer order, variable run lengths and imperfect locality.
    for segment in range(16):
        kind=rng.choice(['reusable','transient','unknown','misclassified'])
        for j in range(rng.randint(1,5)):
            start(kind,2 if kind=='transient' or (kind=='misclassified' and not os.environ.get('SAFE_HINTS')) else 1)
            if kind=='reusable':
                k=rng.randrange(8)
                for n in range(4):
                    if n==2 and rng.randrange(3)==0:op(1,0,k)
                    for i in range(16):op(0,i,(i+k)%8)
            elif kind=='transient':
                for n in range(4):
                    for i in range(16):op(0,i,(i+j*4+n)%8)
            elif kind=='misclassified':
                # A streaming declaration is safe even if reuse unexpectedly appears.
                for n in range(4):
                    for i in range(16):op(0,i,i%8)
            else:
                for n in range(64):
                    if rng.randrange(8)==0:op(1,0,rng.randrange(8))
                    if rng.randrange(16)==0:op(2,rng.randrange(16))
                    op(0,rng.randrange(16),rng.randrange(8))
            end()
raw=[int(x) for r in rows for x in (r['op'],r['slot'],r['res'])]+[255,0,0]
def db(data):return '\n'.join('defb '+','.join(map(str,data[i:i+24])) for i in range(0,len(data),24))
(p/'fixture.inc').write_text('initial_data:\n'+db(list(b for s in initial for b in s))+'\ncommands:\n'+db(raw)+'\n')
(p/'expected.json').write_text(json.dumps(rows))
print(len(rows),'ops',batch+1,'batches')
