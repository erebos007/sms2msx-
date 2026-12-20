import json, csv, hashlib
from pathlib import Path
from collections import defaultdict
p=Path(__file__).parent
rows=json.loads((p/'expected.json').read_text())
results={}
for variant in ('base','cached','v2','fast_base','v3'):
    groups=defaultdict(lambda:{'ops':0,'render':0,'render_s':0.,'seconds':0.,'render_data_w':0,'data_w':0,'ctrl_w':0,'hits':0})
    traces=(p/f'{variant}.tsv').read_text().splitlines()
    assert len(traces)==len(rows),(variant,len(traces),len(rows))
    for i,(r,t) in enumerate(zip(rows,traces)):
        n,s,d,c,mem=t.split('\t')
        assert int(n)==i
        assert mem==r['expect'],(variant,i,r['phase'],r['op'],next((j for j in range(512) if mem[j*2:j*2+2]!=r['expect'][j*2:j*2+2]),None))
        g=groups[r['phase']]
        g['ops']+=1;g['seconds']+=float(s);g['data_w']+=int(d);g['ctrl_w']+=int(c)
        if r['op']==0:
            g['render']+=1;g['render_data_w']+=int(d);g['render_s']+=float(s);g['hits']+=int(d=='0')
            assert int(d) in (0,32), (variant,i,d)
            if variant in ('base','fast_base'):assert d=='32'
    results[variant]=dict(groups)
    print(variant,'PASS',len(rows),'full snapshots',hashlib.sha256((p/f'{variant}.rom').read_bytes()).hexdigest())
print('phase | ops | render hits | data baseline | data cached | render ms base | render ms cached | whole phase gain')
for phase,b in results['base'].items():
    c=results['cached'][phase]
    print(f"{phase:17} {b['ops']:4} {c['hits']:4}/{c['render']:3} {b['data_w']:7} {c['data_w']:7} {b['render_s']*1000:10.3f} {c['render_s']*1000:10.3f} {(1-c['seconds']/b['seconds'])*100:+7.2f}%")
for variant,phase in [('broken_wrap','wrap'),('broken_external','external')]:
    trace=(p/f'{variant}.tsv').read_text().splitlines()
    assert len(trace)==len(rows)
    wrong=[(i,r['phase']) for i,(r,t) in enumerate(zip(rows,trace)) if t.split('\t')[-1]!=r['expect']]
    assert wrong and wrong[0][1]==phase,(variant,wrong[:1])
    print(variant,'EXPECTED FAIL at',wrong[0])
print('V2')
for phase,b in results['base'].items():
    c=results['v2'][phase]
    print(f"{phase:17} {b['ops']:4} {c['hits']:4}/{c['render']:3} {b['data_w']:7} {c['data_w']:7} {b['render_s']*1000:10.3f} {c['render_s']*1000:10.3f} {(1-c['seconds']/b['seconds'])*100:+7.2f}%")
for variant in ('fast_base','v3'):
    a=(p/f'{variant}.tsv').read_text().splitlines()
    b=(p/f'{variant}-control.tsv').read_text().splitlines()
    assert len(a)==len(b)==len(rows)
    mx=0.
    for u,v in zip(a,b):
        x=u.split('\t');y=v.split('\t')
        assert x[0]==y[0] and x[-1]==y[-1]
        mx=max(mx,abs(float(x[1])-float(y[1])))
    assert mx<1e-10,(variant,mx)
    print(variant,'CONTROL PASS max emulated time delta',mx)
print('V3 vs fast_base')
for phase,b in results['fast_base'].items():
    c=results['v3'][phase]
    print(f"{phase:17} {b['ops']:4} {c['hits']:4}/{c['render']:3} {b['data_w']:7} {c['data_w']:7} {b['render_s']*1000:10.3f} {c['render_s']*1000:10.3f} {(1-c['seconds']/b['seconds'])*100:+7.2f}%")
(p/'summary.json').write_text(json.dumps(results,indent=2)+'\n')
