"""Matrix qualification. Raw DI failures are characterized, not passed off as valid cadence."""
from pathlib import Path
import collections,json,statistics,hashlib
p=Path(__file__).parent
schedule=json.loads((p/'schedules.json').read_text())['guarded']
quota=json.loads((p/'quota.json').read_text())
assert len(quota)==262 and sum(quota)==313
names=['normal','unchecked']+[f'{prefix}{phase}_d{d}' for prefix in 'pc' for phase in (0,300,700,1100,1500,2000) for d in (30,120,400,900,1800,3000,5500)]+[f"s{w}" for w in (900,1800,3000,5500)]
def ms(a,b): return (float(b[1])-float(a[1]))*1000
def rounded(x): return round(x,6)
report={}
for name in names:
    rows=[r.split('\t') for r in (p/'output'/f'{name}.tsv').read_text().splitlines()]
    by=collections.defaultdict(list)
    for r in rows: by[r[0]].append(r)
    frames=len(by['frame'])
    assert rows[-1][0]=='done' and (90<=frames<=93 if name.startswith('s') else frames==90) and not by['timeout'],name
    assert [int(r[2]) for r in by['frame']]==list(range(1,frames+1))
    assert len(by['arm'])==len(by['fault'])+1,name
    assert len(by['irq'])==len(by['irqend']),name
    for a,b in zip(by['irq'],by['irqend']): assert float(a[1])<float(b[1])
    epoch=None; q=0; observed=0; check=None; prev=None; idx=None; tick=0; cmd=0; gaps=[]; err=[]; irq=None
    for r in rows:
        event=r[0]; f,t,i,qi,fa,ex,ob,nl,r19,r23,r15,inj=map(int,r[2:14])
        assert r15==0,(name,r)
        if event=='frame':
            if check is not None and name!='unchecked': assert check[0]==check[1],(name,check)
            check=None
            if epoch is not None:
                check=(quota[q],observed); q=(q+1)%262; observed=0
        elif event=='fault':
            assert check==(ex,ob) and (ex!=ob or int(r[14])&1),(name,r,check)
            check=None; epoch=None
        elif event=='arm':
            assert i==qi==nl==0 and r19==r23 and t==tick,(name,r)
            epoch=f; q=0; observed=0; idx=None
        elif event=='line':
            assert epoch is not None and i==(0 if idx is None else (idx+1)%313),(name,r)
            tick+=1; observed+=1
            assert t==tick and nl==schedule['lines'][i] and r19==(nl+r23)%256,(name,r)
            b=t%256
            assert list(map(int,r[14:]))==[b,b^85,(b+37)%256,t%16,(t+4)%16,(t+8)%16],(name,r)
            if prev is not None:
                gap=ms(prev,r); gaps.append(gap)
                if idx is not None:
                    dt=(schedule['times'][i]-schedule['times'][idx])%schedule['period_lines']
                    err.append(abs(gap-dt*0.063697))
            prev=r; idx=i
        elif event=='cmd':
            cmd+=1
            assert list(map(int,r[14:]))[:2]==[cmd,cmd] and r[17:]==['0','1'],(name,r)
        # Tick increments inside ISR, before line marker only; no intermediate
        # breakpoint is placed in the PSG write sequence.
        assert t==tick,(name,r)
    if check is not None and name!='unchecked': assert check[0]==check[1],(name,check)
    assert cmd>=30 if name.startswith("s") else cmd>=45,name
    result=dict(frames=frames,ticks=tick,commands=cmd,faults=len(by['fault']),deferred=len(by['defer']),min_gap_ms=rounded(min(gaps)),max_gap_ms=rounded(max(gaps)),max_epoch_error_ms=rounded(max(err)),short_gaps=sum(x<15 for x in gaps),rom_sha256=hashlib.sha256((p/'output'/f'{name}.rom').read_bytes()).hexdigest())
    if name.startswith(('p','c')):
        assert len(by['inject'])==len(by['maskend'])==1,name
        a,b=by['inject'][0],by['maskend'][0]
        anchor=next(r for r in by['frame'] if r[2]==a[2])
        result.update(phase_ms=rounded(ms(anchor,a)),work_span_ms=rounded(ms(a,b)))
        if name.startswith('c'):
            assert tick==107 and result['faults']==0 and min(gaps)>15 and max(err)<0.4,(name,result)
    elif name.startswith("s"):
        assert not result["faults"] and min(gaps)>15 and max(err)<0.4,(name,result)
        result["commands_per_observed_second"]=rounded(cmd/(frames*0.019937))
    else:
        assert tick==107 and not result['faults']
        result['quota_median_us']=rounded(statistics.median(ms(a,b) for a,b in zip(by['qbegin'],by['qend']))*1000)
        result['vblank_median_us']=rounded(statistics.median(ms(a,b) for a,b in zip(by['irq'],by['irqend']) if int(b[2])>int(a[2]))*1000)
    report[name]=result
raw=[report[n] for n in names if n.startswith('p')]
chunk=[report[n] for n in names if n.startswith('c')]
summary={'cases':len(names),'raw_cases':len(raw),'chunked_cases':len(chunk),'raw_detected':sum(r['faults']>0 for r in raw),'raw_undetected_short':sum(r['faults']==0 and r['short_gaps']>0 for r in raw),'raw_min_gap_ms':min(r['min_gap_ms'] for r in raw),'raw_max_gap_ms':max(r['max_gap_ms'] for r in raw),'raw_max_epoch_error_ms':max(r['max_epoch_error_ms'] for r in raw),'chunk_min_gap_ms':min(r['min_gap_ms'] for r in chunk),'chunk_max_gap_ms':max(r['max_gap_ms'] for r in chunk),'chunk_max_epoch_error_ms':max(r['max_epoch_error_ms'] for r in chunk),'chunk_min_commands':min(r['commands'] for r in chunk),'baseline_commands':report['normal']['commands'],'monitor_added_us':rounded(report['normal']['quota_median_us']-report['unchecked']['quota_median_us']),'monitor_vblank_delta_us':rounded(report['normal']['vblank_median_us']-report['unchecked']['vblank_median_us']),'saturation':{n:{k:report[n][k] for k in ('frames','ticks','commands','commands_per_observed_second','min_gap_ms','max_gap_ms','faults')} for n in names if n.startswith('s')}}
(p/'results.json').write_text(json.dumps({'summary':summary,'cases':report},indent=2)+'\n')
print(json.dumps(summary,indent=2))
print('PASS: structural invariants, PSG/VRAM, 42 chunked cases; raw latency failures documented.')
