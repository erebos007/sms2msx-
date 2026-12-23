from pathlib import Path
import json, hashlib, collections, os
p=Path(__file__).parent
rows=json.loads((p/'expected.json').read_text())
out={}
for variant in os.environ['VARIANTS'].split():
    traces=(p/f'{variant}-0.tsv').read_text().splitlines()
    assert len(traces)==len(rows),(variant,len(traces),len(rows))
    sums=collections.defaultdict(lambda:dict(seconds=0.,writes=0,render=0,hit=0,modes=[0,0,0],ops=0))
    wrong=[]
    batches=[]
    for i,(r,t) in enumerate(zip(rows,traces)):
        n,s,d,c,mode,hits,mem=t.split('\t')
        assert int(n)==i
        if mem!=r['expect']:wrong.append((i,r['phase'],r['batch']))
        g=sums[r['phase']]
        g['seconds']+=float(s);g['writes']+=int(d);g['ops']+=1
        if r['op']==0:
            g['render']+=1
            g['hit']+=int(d=='0')
            g['modes'][int(mode)]+=1
            assert int(d) in [0,32]
        if r['op']==4:batches.append(dict(batch=r['batch'],phase=r['phase'],mode=int(mode),sample_hits=int(hits)))
    if variant=='hinted_broken':
        assert wrong,(variant,'negative control did not fail')
        print(variant,'EXPECTED FAIL',wrong[0]);continue
    if variant=='broken':
        assert wrong and wrong[0][2]==4,(variant,wrong[:1])
        print('broken EXPECTED FAIL',wrong[0]);continue
    assert not wrong,(variant,wrong[:1])
    out[variant]=dict(sums)
    if variant not in ('direct','cache'):
        (p/f'{variant}-batch-decisions.json').write_text(json.dumps(batches,indent=2)+'\n')
    if variant in ('adaptive','hinted'):
        control=(p/f'{variant}-1.tsv').read_text().splitlines()
        assert len(control)==len(traces)
        for u,v in zip(traces,control):
            a=u.split('\t');b=v.split('\t')
            assert a[0]==b[0] and abs(float(a[1])-float(b[1]))<1e-10 and a[4:]==b[4:]
        print(variant,'control PASS')
    print(variant,'PASS',len(rows),hashlib.sha256((p/f'{variant}.rom').read_bytes()).hexdigest())
print('phase direct/cache/adaptive ms | adaptive hit | probe/cache/direct renders | adaptive vs direct/cache')
for phase,d in out['direct'].items():
    c=out['cache'][phase];a=out['adaptive'][phase]
    print(f"{phase:13} {d['seconds']*1000:8.2f} {c['seconds']*1000:8.2f} {a['seconds']*1000:8.2f} {a['hit']:4}/{a['render']:3} {str(a['modes']):19} {100*(1-a['seconds']/d['seconds']):+6.1f}% {100*(1-a['seconds']/c['seconds']):+6.1f}%")
if 'hinted' in out:
    print('HINTED by phase: direct/cache/hinted ms; gain vs cache')
    for phase,d in out['direct'].items():
        c=out['cache'][phase];a=out['hinted'][phase]
        print(phase,round(d['seconds']*1000,3),round(c['seconds']*1000,3),round(a['seconds']*1000,3),round(100*(1-a['seconds']/c['seconds']),2))
for key,grp in out.items():print(key,'total ms',sum(x['seconds'] for x in grp.values())*1000)
(p/'summary.json').write_text(json.dumps(out,indent=2)+'\n')
