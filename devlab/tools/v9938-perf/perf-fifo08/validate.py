"""Validate all commands, FIFO conservation, independent audio quotas and PSG data."""
from pathlib import Path
import collections,json,statistics,hashlib
p=Path(__file__).parent
schedule=json.loads((p/'schedules.json').read_text())['guarded']
quota=json.loads((p/'quota.json').read_text())
modes=('frame','eager','sliced','paced64','paced256')
names=[f'{m}_c{c}_b{b}_w{w}' for m in modes for c in (4,8) for b in (1,4,8) for w in (64,1024)]
def ms(a,b): return (float(b[1])-float(a[1]))*1000
def quantile(a,q): return sorted(a)[int((len(a)-1)*q)]
def stats(a):return {k:round(v,6) for k,v in dict(min=min(a),median=statistics.median(a),p95=quantile(a,.95),max=max(a)).items()}
report={}
for name in names:
    mode,cap,burst,work=name.split('_'); cap=int(cap[1:]); burst=int(burst[1:]); work=int(work[1:])
    rows=[r.split('\t') for r in (p/'output'/f'{name}.tsv').read_text().splitlines()]
    by=collections.defaultdict(list)
    for r in rows:by[r[0]].append(r)
    assert rows[-1][0]=='done' and not by['fault'] and not by['timeout'],name
    assert len(by['arm'])==1 and len(by['enqueue'])==len(by['submit'])==len(by['cmd'])==84,name
    assert [int(r[2]) for r in by['frame']]==list(range(1,1+len(by['frame'])))
    q=0; observed=0; epoch=False; tick=0; prev=None; idx=None; gaps=[]; errors=[]; e=s=c=0
    for r in rows:
        event=r[0]; f,t,i,qi,fa,ex,ob,nl,r19,r23,r15,inj=map(int,r[2:14])
        assert r15==0 and fa==0,(name,r)
        if event=='frame' and epoch:
            assert observed==quota[q],(name,r,observed,q)
            q=(q+1)%262; observed=0
        elif event=='arm':
            assert not epoch and i==qi==nl==0 and r19==r23 and t==tick,(name,r)
            epoch=True
        elif event=='line':
            assert epoch and i==(0 if idx is None else (idx+1)%313),(name,r)
            tick+=1; observed+=1
            assert t==tick and nl==schedule['lines'][i] and r19==(nl+r23)%256,(name,r)
            b=t%256
            assert list(map(int,r[14:]))==[b,b^85,(b+37)%256,t%16,(t+4)%16,(t+8)%16],(name,r)
            if prev is not None:
                gap=ms(prev,r); gaps.append(gap)
                dt=(schedule['times'][i]-schedule['times'][idx])%schedule['period_lines']
                errors.append(abs(gap-dt*0.063697))
            prev=r; idx=i
        elif event in ('enqueue','submit','cmd','full','done'):
            if event=='enqueue':e+=1
            if event=='submit':s+=1
            if event=='cmd':
                c+=1
                assert list(map(int,r[14:19]))==[c,c,8 if c%4==0 else 64,0,1],(name,r)
            produced,target,pending,peak,waits,polls,submitted,completed,active,idles=map(int,r[19:] if event=='cmd' else r[14:])
            assert (produced,submitted,completed)==(e,s,c),(name,r,e,s,c)
            assert pending==e-s and active==s-c and 0<=pending<=peak<=cap and active in (0,1),(name,r)
            assert e<=target<=84 and target<=f*burst,(name,r)
            if event=='full': assert pending==cap
        assert t==tick,(name,r)
    assert e==s==c==84 and pending==active==0 and min(gaps)>15 and max(errors)<0.4,(name,e,s,c,min(gaps),max(errors))
    enqueue=by['enqueue']; submits=by['submit']; completions=by['cmd']
    elapsed=ms(by['frame'][0],rows[-1]); poll_to_submit=[ms(a,b) for a,b in zip(enqueue,submits)]
    service=[ms(a,b) for a,b in zip(submits,completions)]
    # Gap after completion observation, not physical CE-fall timestamp.
    idle_gap=[ms(a,b) for a,b in zip(completions,submits[1:])]
    report[name]=dict(mode=mode,capacity=cap,burst=burst,work=work,elapsed_ms=round(elapsed,6),commands_per_s=round(84000/elapsed,6),frames=len(by['frame']),ticks=tick,polls=polls,full_wait_iterations=waits,peak_pending=peak,background_slices=idles,background_iterations=idles*(int(mode[5:]) if mode.startswith('paced') else 0),queue_delay_ms=stats(poll_to_submit),observed_service_ms=stats(service),observed_relaunch_gap_ms=stats(idle_gap),min_audio_gap_ms=round(min(gaps),6),max_audio_gap_ms=round(max(gaps),6),max_audio_schedule_error_ms=round(max(errors),6),rom_sha256=hashlib.sha256((p/'output'/f'{name}.rom').read_bytes()).hexdigest())
summary={m:{'median_elapsed_ms':round(statistics.median(r['elapsed_ms'] for r in report.values() if r['mode']==m),3),'median_polls':statistics.median(r['polls'] for r in report.values() if r['mode']==m),'max_audio_error_ms':max(r['max_audio_schedule_error_ms'] for r in report.values() if r['mode']==m)} for m in modes}
(p/'results.json').write_text(json.dumps({'cases':report,'summary':summary},indent=2)+'\n')
print(json.dumps(summary,indent=2))
for n,r in report.items():
 if r['capacity']==4 and r['burst']==4:
    print(n, round(r['elapsed_ms'],2),r['polls'],r['peak_pending'],r['background_iterations'],round(r['queue_delay_ms']['p95'],2))
print('PASS: 60 configurations, strict FIFO, 5040 command completions, clock and PSG checks.')
