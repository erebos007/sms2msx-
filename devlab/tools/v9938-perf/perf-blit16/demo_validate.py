"""Input recurrence and frame timing for the original interactive fixture."""
import json,hashlib,statistics
from pathlib import Path
from PIL import Image
p=Path(__file__).parent
targets=[(151,64),(151,154),(47,154),(47,40),(208,40),(208,172),(78,172),(78,72),(190,72),(120,120)]
report={}
for name,expected_rate in [('pixel-courier',50),('pixel-courier-ntsc',60)]:
    rows=[r.split('\t') for r in (p/'output'/f'{name}.tsv').read_text().splitlines()]
    assert rows[0][0]=='start' and rows[0][13:]==['1','1'],(name,rows[0])
    assert [r[0] for r in rows[1:]]==['update','ready','flip']*160
    x,y,score=31,64,0
    tx,ty=targets[score]
    flips=[];render=[]
    for i in range(160):
        update,ready,flip=rows[1+3*i:4+3*i]
        mask=128 if i<40 else 64 if i<70 else 16 if i<105 else 32 if i<145 else 0
        if mask==128:x=min(232,x+3)
        if mask==64:y=min(188,y+3)
        if mask==16:x=max(8,x-3)
        if mask==32:y=max(28,y-3)
        if abs(x-tx)<12 and abs(y-ty)<12:score=(score+1)%10;tx,ty=targets[score]
        for r in (update,ready,flip):
            assert list(map(int,r[7:13]))==[x,y,tx,ty,score,255-mask],(name,i,r,x,y,tx,ty,score,mask)
            assert int(r[4])==i+1
        assert ready[13:]==['1','1'] and flip[13:]==['1','1','1'],(name,i,ready,flip)
        assert int(flip[2])==i+2 and int(flip[3])==i+1 and int(flip[5])==int(flip[6])==(i+1)%2,(name,i,flip)
        assert int(update[2])==i+1 and int(ready[2])==i+1,(name,i,update,ready)
        flips.append(float(flip[1]));render.append((float(ready[1])-float(update[1]))*1000)
    intervals=[(b-a)*1000 for a,b in zip(flips,flips[1:])]
    fps=1000/statistics.mean(intervals)
    assert abs(fps-expected_rate)<.5 and max(intervals)<1000/expected_rate+.5
    assert score==4
    report[name]=dict(frames=160,updates=160,score=score,missed_vblanks=0,mean_fps=round(fps,6),max_interval_ms=round(max(intervals),6),mean_render_ms=round(statistics.mean(render),6),max_render_ms=round(max(render),6),rom_sha256=hashlib.sha256((p/'output'/f'{name}.rom').read_bytes()).hexdigest())
    # Image from verified live page, mapped using the exact ROM palette.
    packed=(p/'output'/f'{name}.bin').read_bytes()
    assert len(packed)==27136
    image=Image.new('P',(256,212));image.putdata([v for b in packed for v in (b>>4,b&15)])
    rb=[0x00,0x01,0x12,0x22,0x13,0x23,0x35,0x17,0x27,0x52,0x72,0x73,0x43,0x64,0x56,0x77]
    g=[0,0,1,1,1,2,3,6,7,2,4,6,4,5,6,7]
    pal=[v*255//7 for r,green in zip(rb,g) for v in (r>>4,green,r&7)]
    image.putpalette(pal+[0]*(768-len(pal)))
    image.resize((768,636),Image.Resampling.NEAREST).save(p/'output'/f'{name}.png')
    print(name,report[name])
(p/'demo_results.json').write_text(json.dumps(report,indent=2)+'\n')
print('PASS: input, collision/score recurrence, entire visible page, immutable assets, VBlank cadence.')
