import json,hashlib,collections
from pathlib import Path
p=Path(__file__).parent
rows=json.loads((p/'expected.json').read_text())
out={}
for variant in ('serial','queue','broken'):
    a=(p/f'{variant}-0.tsv').read_text().splitlines();b=(p/f'{variant}-1.tsv').read_text().splitlines()
    assert len(a)==len(b)==len(rows),(variant,len(a),len(rows))
    sums=collections.defaultdict(lambda:dict(seconds=0.,polls=0,ops=0));wrong=[];peak=0;lag=0;wrap=False
    for i,(r,x,y) in enumerate(zip(rows,a,b)):
        u=x.split('\t');v=y.split('\t')
        assert u[0]==v[0]==str(i) and abs(float(u[1])-float(v[1]))<1e-10 and u[3:]==v[3:],(variant,i)
        _,t,polls,res,readback,sub,comp,count,busy,maxcount,mem=u
        assert int(count)<=4 and int(busy)<=1
        assert (int(sub)-int(comp))%256==int(count)+int(busy),(variant,i,sub,comp,count,busy)
        peak=max(peak,int(maxcount))
        lag=max(lag,(int(sub)-int(comp))%256)
        if int(sub)==0 and i>0:wrap=True
        if int(res)!=r['result'] or int(readback)!=r['readback'] or int(sub)!=r['submitted']:wrong.append((i,r['phase'],'CPU'))
        if r['op']>=2 and (mem!=r['expect'] or int(sub)!=int(comp) or int(count) or int(busy)):wrong.append((i,r['phase'],'fence/VRAM'))
        g=sums[r['phase']];g['seconds']+=float(t);g['polls']+=int(polls);g['ops']+=1
    if variant=='broken':
        assert wrong and wrong[0][1]=='dependencies',(variant,wrong[:1])
        print('broken EXPECTED FAIL',wrong[0]);continue
    assert not wrong,(variant,wrong[:1])
    if variant=='queue':assert peak==4 and lag==5 and wrap,(peak,lag,wrap)
    print(variant,'PASS',len(rows),'peak pending',peak,'peak outstanding',lag,'counter wrap',wrap,hashlib.sha256((p/f'{variant}.rom').read_bytes()).hexdigest())
    out[variant]=dict(sums)
for phase,b in out['serial'].items():
    q=out['queue'][phase]
    print(phase,f"{b['seconds']*1000:.3f} -> {q['seconds']*1000:.3f} ms, reduction {(1-q['seconds']/b['seconds'])*100:+.2f}%, polls {b['polls']} -> {q['polls']}")
(p/'summary.json').write_text(json.dumps(out,indent=2)+'\n')
