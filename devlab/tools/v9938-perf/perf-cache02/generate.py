import json, random
from pathlib import Path
p=Path(__file__).parent
rng=random.Random(0x9938)
initial=[bytearray(rng.randrange(256) for _ in range(32)) for i in range(8)]
src=[bytearray(v) for v in initial]
vram=bytearray(512)
rows=[]
phase=''
def op(kind,slot=0,res=0):
    global src,vram
    if kind==0:vram[slot*32:slot*32+32]=src[res]
    elif kind==1:
        src[res][0]=(src[res][0]+1)%256
        if not src[res][0]:src[res][1]=(src[res][1]+1)%256
    elif kind==2:vram[slot*32:slot*32+32]=bytes([255])*32
    rows.append(dict(phase=phase,op=kind,slot=slot,res=res,expect=vram.hex()))
def start(name):
    global phase
    phase=name
    op(3)
phase='warm'
for i in range(16):op(0,i,i%8)
phase='100pct_hit'
for _ in range(12):
    for i in range(16):op(0,i,i%8)
start('100pct_miss')
for j in range(12):
    for i in range(16):op(0,i,(i+j+1)%8)
start('mixed')
for j in range(24):
    for i in range(16):op(0,i,(i+j//4)%8)
start('mutation')
for i in range(16):op(0,i,i%8)
for j in range(16):
    op(1,0,j%8)
    for i in range(16):op(0,i,i%8)
# 256 further mutations alias the old 8-bit tag; the content differs.
start('wrap')
for i in range(16):op(0,i,0)
for _ in range(256):op(1,0,0)
for i in range(16):op(0,i,0)
start('external')
for i in range(16):op(0,i,i%8)
for j in range(64):
    i=j%16
    op(2,i)
    op(0,i,i%8)
    op(0,(i+1)%16,(i+1)%8)
start('layout_flush')
for i in range(16):op(0,i,i%8)
op(3)
for i in range(16):op(0,i,i%8)
op(3)
for i in range(16):op(0,i,i%8)
# Seeded mixed events provide a broader oracle.
start('random')
for j in range(500):
    k=rng.choices([0,1,2,3], weights=[80,12,6,2])[0]
    op(k,rng.randrange(16),rng.randrange(8))
# Sweep a precise hit ratio after priming, with stable source generations.
for ratio in (10,15,20,25,50):
    start('prime_'+str(ratio))
    resource=0
    op(0,0,resource)
    phase='ratio_'+str(ratio)
    # Exact per-20 sequence (hits distributed throughout the phase).
    for i in range(200):
        if (i+1)*ratio//100==i*ratio//100:
            resource=(resource+1)%8
        op(0,0,resource)
raw=[int(x) for r in rows for x in (r['op'],r['slot'],r['res'])]+[255,0,0]
def db(data):return '\n'.join('defb '+','.join(map(str,data[i:i+24])) for i in range(0,len(data),24))
(p/'fixture.inc').write_text('initial_data:\n'+db(list(b for s in initial for b in s))+'\ncommands:\n'+db(raw)+'\n')
(p/'expected.json').write_text(json.dumps(rows))
print(len(rows),'operations')
