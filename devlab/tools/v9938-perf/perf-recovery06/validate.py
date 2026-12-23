"""Independent trace checks; thresholds are fixture-specific, not hardware guarantees."""
from pathlib import Path
import collections, json, statistics, hashlib
p=Path(__file__).parent
schedule=json.loads((p/'schedules.json').read_text())['guarded']
quota=json.loads((p/'quota.json').read_text())
assert len(quota)==262 and sum(quota)==313 and set(quota)=={1,2}
names=('normal','drop','mask','longdi','drop_defer','mask_defer','longdi_defer','drop_pending','mask_pending','longdi_pending','normal_pending','control')
expected_faults=(0,1,2,2,1,2,1,1,2,1,0,0)
report={}
for name, nf in zip(names,expected_faults):
    raw=(p/f'{name}.tsv').read_text().splitlines()
    rows=[r.split('\t') for r in raw if not r.startswith('ports\t')]
    counts=collections.Counter(r[0] for r in rows)
    assert counts['done']==1 and rows[-1][0]=='done' and not counts['timeout'],name
    assert counts['fault']==nf and counts['arm']==nf+1,name
    assert counts['frame']==530 and counts['cmd']>=200,name
    frame=0; tick=0; cmd=0; epoch=None; q=0; observed=0; check=None
    last_line=None; last_idx=None; gaps=[]; err=[]; records=[]
    for r in rows:
        event=r[0]; time=float(r[1]); f,t,i,qi,fa,ex,ob,nl,r19,r23,r15,inj=map(int,r[2:14])
        assert r15==0,(name,r)
        if event=='frame':
            if check is not None: assert check[0]==check[1],(name,check)
            frame+=1; assert f==frame
            check=None
            if epoch is not None:
                check=(quota[q],observed); q=(q+1)%262; observed=0
        elif event=='fault':
            assert check==(ex,ob),(name,r,check)
            pending=int(r[14])&1
            assert ex!=ob or pending,(name,r)
            check=None
            records.append(dict(frame=f,expected=ex,observed=ob,pending=pending,time=time))
            epoch=None
        elif event=='arm':
            assert i==qi==nl==0 and r19==r23 and t==tick,(name,r)
            epoch=f; q=0; observed=0; last_idx=None
        elif event=='line':
            assert epoch is not None and i== (0 if last_idx is None else (last_idx+1)%313),(name,r)
            tick+=1; observed+=1
            assert t==tick and nl==schedule['lines'][i] and r19==(nl+r23)%256,(name,r)
            b=t%256
            assert list(map(int,r[14:]))==[b,b^85,(b+37)%256,t%16,(t+4)%16,(t+8)%16],(name,r)
            if last_line is not None:
                gap=(time-last_line)*1000; gaps.append(gap)
                if last_idx is not None:
                    dt=(schedule['times'][i]-schedule['times'][last_idx])%schedule['period_lines']
                    err.append(abs(gap-dt*0.063697))
            last_line=time; last_idx=i
        elif event=='cmd':
            cmd+=1
            assert list(map(int,r[14:]))[:2]==[cmd,cmd] and r[17:]==['0','1'],(name,r)
        assert t==tick,(name,r,tick)
    if check is not None: assert check[0]==check[1],(name,check)
    assert min(gaps)>15 and max(err)<0.25,(name,min(gaps),max(err))
    for fault in records:
        next_arm=next(r for r in rows if r[0]=='arm' and float(r[1])>fault['time'])
        fault['arm_delay_ms']=round((float(next_arm[1])-fault['time'])*1000,3)
    report[name]=dict(ticks=tick,frames=frame,commands=cmd,faults=nf,deferred=counts['defer'],injections=counts['inject'],min_gap_ms=round(min(gaps),3),max_gap_ms=round(max(gaps),3),max_schedule_error_ms=round(max(err),3),fault_details=records,rom_sha256=hashlib.sha256((p/f'{name}.rom').read_bytes()).hexdigest())
    print(name, {k:v for k,v in report[name].items() if k not in ('fault_details','rom_sha256')})
assert (p/'normal_pending.tsv').read_text().splitlines()==(p/'control.tsv').read_text().splitlines()[:-1]
assert (p/'control.tsv').read_text().splitlines()[-1]=='ports\t3792\t3792'
assert report['normal_pending']['rom_sha256']==report['control']['rom_sha256']
assert report['normal_pending']['ticks']==632
for name in ('drop_pending','mask_pending','longdi_pending'):
    assert report[name]['faults']==report[name]['injections'] and report[name]['deferred']==(name=='longdi_pending')
(p/'results.json').write_text(json.dumps(report,indent=2)+'\n')
print('PASS: independent quotas, sequence, PSG data, VRAM, native register restoration and recovery.')
