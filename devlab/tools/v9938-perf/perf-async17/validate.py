"""Independent simulation, immutable-generation and cadence validation."""
from pathlib import Path
import collections, hashlib, json, statistics
from PIL import Image

p=Path(__file__).parent
targets=[(151,64),(151,154),(47,154),(47,40),(208,40),(208,172),(78,172),(78,72),(190,72),(120,120)]
def read(name):
    rows=[]
    for line in (p/'output'/f'{name}.tsv').read_text().splitlines():
        a=line.split('\t'); assert len(a)==45,(name,len(a))
        nums=list(map(int,a[2:]))
        m=dict(zip('vb flips updates front back state mode fast qn active err gen lastflip pub audio beep submits completes work'.split(),nums[:19]))
        rows.append(dict(event=a[0],time=float(a[1]),**m,live=nums[19:29],snap=nums[29:39],psg=nums[39],frontok=nums[40],immutable=nums[41],special=nums[42]))
    return rows

def route(n,baseline):
    x,y,score,beep=31,64,0,0
    arr={}
    for tick in range(1,n+1):
        phase=(tick-1)%240+1
        mask=128 if phase<=40 else 64 if phase<=70 else 16 if phase<=105 else 32 if phase<=145 else 0
        load=int(not baseline and 61<=phase<=156)
        mask|=load
        if mask&128:x=min(232,x+3)
        if mask&64:y=min(188,y+3)
        if mask&16:x=max(8,x-3)
        if mask&32:y=max(28,y-3)
        tx,ty=targets[score]
        if abs(x-tx)<12 and abs(y-ty)<12:
            score=(score+1)%10;tx,ty=targets[score];beep=5
        psg=9 if beep else 0
        beep=max(0,beep-1)
        d1=40+2*(tick%64); d2=210-d1;d3=80+2*((tick+24)%64)
        arr[tick]=([x,y,tx,ty,score,255-mask,load,d1,d2,d3],beep,psg)
    return arr

def cadence(rows,lo,hi):
    sub=[r for r in rows if lo<=r['vb']<=hi]
    gaps=[b['vb']-a['vb'] for a,b in zip(sub,sub[1:])]
    ms=[1000*(b['time']-a['time']) for a,b in zip(sub,sub[1:])]
    assert gaps
    return dict(flips=len(sub),gaps=dict(collections.Counter(gaps)),fps=round(1000/statistics.mean(ms),6),worst_ms=round(max(ms),6))

def validate(name,n,baseline,standard):
    rows=read(name)
    assert rows[0]['event']=='start' and rows[-1]['event']=='end',name
    sim=route(n,baseline)
    ticks=[r for r in rows if r['event']=='tick']
    assert [r['vb'] for r in ticks]==list(range(1,n+1)),name
    for r in ticks:
        t=r['vb']
        assert r['updates']==r['audio']==t and (r['live'],r['beep'],r['psg'])==sim[t],(name,r,sim[t])
    fps=1/statistics.mean(b['time']-a['time'] for a,b in zip(ticks,ticks[1:]))
    assert abs(fps-(60 if standard=='ntsc' else 50))<.5,(name,fps)
    max_tick_error=max(abs((b['time']-a['time'])*1000-1000/fps) for a,b in zip(ticks,ticks[1:]))
    assert max_tick_error<.6,(name,max_tick_error)
    stage='idle';frame=None;lastflip=0;lastgen=0;pending=False;submitted=completed=0
    ready_times=[];flips=[];qhigh=0
    for r in rows:
        event=r['event']
        assert r['frontok']==r['immutable']==r['special']==1 and r['err']==0,(name,r)
        assert r['submits']>=r['completes'] and r['submits']-r['completes']<=1,(name,r)
        if stage!='idle':
            assert r['snap']==frame['snap'] and r['gen']==frame['gen'],(name,r,frame)
        if event=='admit':
            assert stage=='idle' and r['state']==1 and r['gen']==r['vb'] and r['gen']>lastgen,(name,r)
            assert r['snap']==sim[r['gen']][0] and r['front']!=r['back'],(name,r)
            stage='render';frame=r;submitted=completed=0;pending=False
        elif event=='submit':
            assert stage=='render' and not pending and r['active']==1 and 0<r['qn']<=21,(name,r)
            pending=True;submitted+=1;qhigh=max(qhigh,r['qn'])
        elif event=='complete':
            assert stage=='render' and pending and r['active']==0,(name,r)
            pending=False;completed+=1
        elif event=='ready':
            assert stage=='render' and not pending and submitted==completed and r['state']==2 and r['qn']==r['active']==0,(name,r)
            # At least player, target and HUD; 3 extra drawn when loaded.
            assert submitted>=3+3*r['snap'][6],(name,r)
            ready_times.append((r['gen'],r['snap'][6],1000*(r['time']-frame['time'])))
            stage='ready'
        elif event=='flip':
            assert stage=='ready' and r['state']==0 and r['front']==r['back'] and r['pub']==r['gen']>lastgen,(name,r)
            assert r['vb']==r['lastflip'] and r['vb']-r['gen'] in (1,2), (name,r)
            assert r['flips']==len(flips)+1 and r['front']==r['flips']%2,(name,r)
            assert lastflip==0 or r['vb']-lastflip in (1,2),(name,r,lastflip)
            flips.append(r);lastflip=r['vb'];lastgen=r['gen'];stage='idle'
    phases=[]
    for start in range(0,n,240):
        light=cadence(flips,start+2,start+60)
        load=cadence(flips,start+70,start+150)
        recovery=cadence(flips,start+182,start+240)
        assert set(light['gaps'])=={1} and set(recovery['gaps'])=={1},(name,light,recovery)
        assert set(load['gaps'])==({1} if baseline else {2}),(name,load)
        transitions=[(r['vb'],r['mode']) for before,r in zip(ticks,ticks[1:]) if before['mode']!=r['mode'] and start<r['vb']<=start+240]
        assert len(transitions)==(0 if baseline else 2),(name,transitions)
        if not baseline:assert transitions[0][1]==1 and transitions[1][1]==0
        phases.append(dict(light=light,load=load,recovery=recovery,mode_transitions=transitions))
    result=dict(ticks=n,simulation_hz=round(fps,6),max_tick_interval_error_ms=round(max_tick_error,6),flips=len(flips),skipped_generations=n-1-len(flips),max_generation_age=max(r['vb']-r['pub'] for r in flips),max_flip_gap_ms=round(max(1000*(b['time']-a['time']) for a,b in zip(flips,flips[1:])),6),queue_high=qhigh,submits=rows[-1]['submits'],completes=rows[-1]['completes'],work_slices=rows[-1]['work'],score=ticks[-1]['live'][4],audio_ticks=rows[-1]['audio'],max_render_ms={str(load):round(max(t for _,l,t in ready_times if l==load),6) for load in set(l for _,l,_ in ready_times)},phases=phases,unpublished_state=stage)
    # Exact gameplay/audio signature independent of render load and space key.
    sig=[(r['vb'],r['live'][:5],r['live'][5]|1,r['audio'],r['beep'],r['psg']) for r in ticks]
    return result,sig

def image(name):
    packed=(p/'output'/f'{name}.bin').read_bytes()
    assert len(packed)==27136
    image=Image.new('P',(256,212));image.putdata([v for b in packed for v in (b>>4,b&15)])
    rb=[0x00,0x01,0x12,0x22,0x13,0x23,0x35,0x17,0x27,0x52,0x72,0x73,0x43,0x64,0x56,0x77]
    g=[0,0,1,1,1,2,3,6,7,2,4,6,5,6,7]
    pal=[v*255//7 for r,green in zip(rb,g) for v in (r>>4,green,r&7)]
    image.putpalette(pal+[0]*(768-len(pal)))
    image.resize((768,636),Image.Resampling.NEAREST).save(p/'output'/f'{name}.png')

report={}
for standard in ('pal','ntsc'):
    rom=f'pixel-courier-async-{standard}'
    res,sig=validate(rom,240,False,standard)
    base,base_sig=validate(rom+'-baseline',240,True,standard)
    repeat,repeat_sig=validate(rom+'-repeat',720,False,standard)
    assert sig==base_sig==repeat_sig[:240],standard
    res['rom_sha256']=hashlib.sha256((p/'output'/f'{rom}.rom').read_bytes()).hexdigest()
    report[standard]=dict(stress=res,baseline=base,repeat=repeat,gameplay_audio_equal=True)
    image(rom)
    print(standard,res)
    print('repeat',repeat['ticks'],repeat['flips'],'flips; transitions',[r['mode_transitions'] for r in repeat['phases']])
early=read('bad-early-ready')
early_bad=[r for r in early if r['event']=='ready' and (not r['special'] or r['qn'] or r['active'])]
assert early_bad and any(not r['frontok'] for r in early if r['event']=='flip')
skip=read('bad-skip-sim');skipped=[r['vb'] for r in skip if r['event']=='tick']
assert skip[-1]['event']=='end' and skip[-1]['vb']==240 and len(skipped)<240 and skip[-1]['updates']==skip[-1]['audio']==len(skipped)
report['negative_controls']=dict(early_ready_rejected=len(early_bad),skipped_logic_ticks=240-len(skipped))
print('negative controls',report['negative_controls'])
(p/'results.json').write_text(json.dumps(report,indent=2)+'\n')
print('PASS: independent logic/audio recurrence, exact load-neutral trajectory, page composition, immutable front/assets, ordered CE completions, 1/2 VBlank pacing, recovery hysteresis.')
