from pathlib import Path
import math, json, statistics, hashlib
p=Path(__file__).parent
out={}
def parse(line):
    a=line.split('\t')
    return dict(event=a[0],time=float(a[1]),**dict(zip(('frame','due','audio','logic','checksum','last','sub','complete','req','snap','phase','active','front','back','height','colour'),map(int,a[2:18]))),extra=a[18:])
def pct(values,q):
    return sorted(values)[math.ceil(len(values)*q)-1] if values else 0
for hz in (60,50):
 for work in (0,400,1000,2500):
  for kind in ('coupled','blocking','async','native_blocking','native_async','native_early','native_vblank','overload','broken','broken_r15'):
    if kind.startswith('broken') and (hz!=60 or work!=0):continue
    if (work==2500)!=(kind=='overload'):continue
    name=f'{kind}-{hz}-{work}'
    rows=[parse(x) for x in (p/f'{name}.tsv').read_text().splitlines()]
    assert rows,name
    irqs=[r for r in rows if r['event']=='irq']; audio=[r for r in rows if r['event']=='audio']; logic=[r for r in rows if r['event']=='logic']; submits=[r for r in rows if r['event']=='submit']; commits=[r for r in rows if r['event']=='commit']
    done=rows[-1]
    bad=[]
    for r in irqs:
        if r['extra']!=['0']:bad.append(('R15',r['frame'],r['extra']))
    for r in submits:
        if int(r['extra'][0])!=31+32*r['front'] or r['back']==r['front'] or r['sub']!=r['complete']+1:bad.append(('submit',r['frame'],r['extra']))
    for r in commits:
        if int(r['extra'][0])!=31+32*r['front'] or r['front']!=r['back'] or r['sub']!=r['complete'] or r['extra'][2]!='0' or r['extra'][1]!=f"{r['colour']:02x}"*(r['height']*128):bad.append(('commit',r['frame'],r['extra'][0]))
    if kind.startswith('broken'):
        assert bad or done['event']=='timeout' or len(irqs)!=240,(name,'negative passed')
        print(name,'EXPECTED FAIL',bad[:1],done['event'],len(irqs))
        out[name]={'expected_fail':True,'first':bad[:1],'last_event':done['event'],'irq_count':len(irqs)}
        continue
    assert not bad,(name,bad[:1])
    assert done['event']=='done' and len(irqs) in range(240,248),(name,done['event'],len(irqs))
    assert [r['frame'] for r in irqs]==list(range(1,len(irqs)+1))
    intervals=[b['time']-a['time'] for a,b in zip(irqs,irqs[1:])]
    assert all(0.9/hz<t<1.1/hz for t in intervals),(name,min(intervals),max(intervals))
    for r in irqs:
        assert r['due']==r['frame']*60//hz and r['phase']==r['frame']*60%hz,(name,r)
        if kind!='coupled':assert r['audio']==r['due']
    assert [r['logic'] for r in logic]==list(range(1,len(logic)+1))
    assert [r['audio'] for r in audio]==list(range(1,len(audio)+1))
    assert all(int(r['extra'][0])==r['audio']%16 for r in audio),(name,'PSG volume mismatch')
    assert all(r['checksum']==(r['logic']*(r['logic']+1)//2)%65536 for r in logic)
    assert done['logic']==len(logic) and done['audio']==len(audio)
    assert done['sub']==done['complete']==len(submits)==len(commits)
    assert done['active']==0
    assert [r['sub'] for r in submits]==list(range(1,len(submits)+1))
    assert [r['complete'] for r in commits]==list(range(1,len(commits)+1))
    for s,c in zip(submits,commits):
        assert all(s[k]==c[k] for k in ('req','snap','height','colour','back'))
        assert s['time']<c['time']
    due_time={}
    for r in irqs:
        for tick in range((r['frame']-1)*60//hz+1,r['due']+1):due_time[tick]=r['time']
    latency=[r['time']-due_time[r['logic']] for r in logic]
    frame_gap=[c['frame']-s['req'] for s,c in zip(submits,commits)]
    # VBlank hook timestamp is after BIOS IRQ entry; commit offset is from hook.
    irq_times={r['frame']:r['time'] for r in rows if r['event']=='vblank'}
    flip_delay=[c['time']-irq_times[c['frame']] for c in commits]
    maxdi=float(done['extra'][0])
    assert maxdi<0.001,(name,maxdi)
    if kind in ('native_early','native_vblank'):
        assert max(flip_delay,default=0)<0.001,(name,max(flip_delay))
    if kind=='overload':assert done['logic']<done['due']==done['audio'] and done['due']-done['logic']>10,(name,done)
    elif kind!='coupled':assert done['logic']==done['due']==done['audio'],(name,done)
    else:assert done['logic']==done['audio']==done['complete']
    phases={'light':0,'heavy':0,'alternating':0,'medium':0}
    for r in submits:
        f=r['req'];phases['light' if f<=60 else 'heavy' if f<=120 else 'alternating' if f<=180 else 'medium']+=1
    ainterval=[b['time']-a['time'] for a,b in zip(audio,audio[1:])]
    d=dict(frames=len(irqs),due=done['due'],logic=done['logic'],audio=done['audio'],complete=done['complete'],phases=phases,
           irq_hz=1/statistics.mean(intervals),irq_min_ms=min(intervals)*1000,irq_max_ms=max(intervals)*1000,
           logic_p95_ms=pct(latency,.95)*1000,logic_max_ms=max(latency)*1000,logic_backlog_max=max(r['due']-r['logic'] for r in irqs),
           flip_p95_ms=pct(flip_delay,.95)*1000,flip_max_ms=max(flip_delay,default=0)*1000,render_frames_max=max(frame_gap,default=0),
           audio_min_ms=min(ainterval)*1000,audio_max_ms=max(ainterval)*1000,maxdi_us=maxdi*1e6,maxirq_us=float(done["extra"][1])*1e6,
           sha256=hashlib.sha256((p/f'{name}.rom').read_bytes()).hexdigest())
    out[name]=d
    print(name,'PASS',f"frames {d['frames']} logic/audio {d['logic']}/{d['audio']}/{d['due']} render {d['complete']} logic p95/max {d['logic_p95_ms']:.2f}/{d['logic_max_ms']:.2f}ms flip p95 {d['flip_p95_ms']:.2f}ms DI max {d['maxdi_us']:.1f}us")
(p/'summary.json').write_text(json.dumps(out,indent=2)+'\n')
