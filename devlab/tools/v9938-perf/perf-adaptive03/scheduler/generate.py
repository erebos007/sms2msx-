import json, random
from pathlib import Path
p=Path(__file__).parent
rows=[];vram=bytearray(16384);result=readback=sub=0;phase=''
def op(k,a=0,b=0,c=0):
    global result,readback,sub
    if k==0:
        vram[a*128:(a+b)*128]=bytes([c])*(b*128);sub=(sub+1)%256
    elif k==1:result=(result+a+256*b)%256
    elif k==3:vram[0]=a
    elif k==4:readback=vram[0]
    rows.append(dict(phase=phase,op=k,a=a,b=b,c=c,result=result,readback=readback,submitted=sub,expect=vram.hex() if k>=2 else ''))
def work(n):op(1,n%256,n//256)
phase='independent'
for i in range(12):
    op(0,0,32,(i+1)*17)
    work(400)
    op(0,32,32,0xdd)
    work(400)
    op(2)
phase='saturation'
for j in range(16):
    for i in range(10):
        op(0,i%5*8,24,(i+1)*17)
    op(2)
phase='dependencies'
for i in range(12):
    op(0,0,64,(i+1)*17)
    op(3,0xfe) # write must happen AFTER HMMV; negative control omits barrier
    op(4)
phase='mixed'
rng=random.Random(0x9938)
for j in range(20):
    for i in range(rng.randint(1,7)):
        op(0,rng.randrange(0,64,8),rng.randrange(8,33,8),rng.randrange(256))
        work(rng.randrange(0,800))
    op(4)
    if j%3==0:op(3,rng.randrange(256))
    op(2)
raw=[x for r in rows for x in (r['op'],r['a'],r['b'],r['c'])]+[255,0,0,0]
(p/'fixture.inc').write_text('fixtures:\n'+'\n'.join('defb '+','.join(map(str,raw[i:i+24])) for i in range(0,len(raw),24))+'\n')
(p/'expected.json').write_text(json.dumps(rows))
print(len(rows),'ops')
