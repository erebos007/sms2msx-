import json
from pathlib import Path
p=Path(__file__).parent
rows=[]
vram=bytearray(16384)
result=0
for h,work in [(8,0),(8,40),(8,400),(64,0),(64,40),(64,400),(64,1600)]:
    for j in range(8):
        colour=((len(rows)%15)+1)*17
        vram[:128*h]=bytes([colour])*(128*h)
        result=(result+work)%256
        rows.append(dict(height=h,work=work,colour=colour,result=result,expect=vram.hex()))
raw=[v for r in rows for v in [r['height'],r['colour'],r['work']%256,r['work']//256]]+[255,0,0,0]
(p/'fixture.inc').write_text('fixtures:\n'+'\n'.join('defb '+','.join(map(str,raw[i:i+24])) for i in range(0,len(raw),24))+'\n')
(p/'expected.json').write_text(json.dumps(rows))
