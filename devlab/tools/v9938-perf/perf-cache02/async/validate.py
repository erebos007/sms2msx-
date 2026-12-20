from pathlib import Path
import json, hashlib
from collections import defaultdict
p=Path(__file__).parent
expected=json.loads((p/'expected.json').read_text())
out={}
for variant in ('serial','overlap'):
    a=(p/f'{variant}-0.tsv').read_text().splitlines()
    b=(p/f'{variant}-1.tsv').read_text().splitlines()
    assert len(a)==len(b)==len(expected),(variant,len(a),len(b))
    groups=defaultdict(lambda:{'seconds':0.,'polls':0,'ops':0})
    for i,(r,x,y) in enumerate(zip(expected,a,b)):
        idx,t,polls,result,mem=x.split('\t')
        idx2,t2,_,result2,mem2=y.split('\t')
        assert idx==idx2==str(i)
        assert abs(float(t)-float(t2))<1e-10
        assert int(result)==int(result2)==r['result'],(variant,i,result,r['result'])
        assert mem==mem2==r['expect'],(variant,i,next((j for j in range(16384) if mem[j*2:j*2+2]!=r['expect'][j*2:j*2+2]),None))
        g=groups[f"{r['height']}x{r['work']}"]
        g['seconds']+=float(t);g['polls']+=int(polls);g['ops']+=1
    print(variant,'PASS',len(a),hashlib.sha256((p/f'{variant}.rom').read_bytes()).hexdigest())
    out[variant]=dict(groups)
bad=(p/'broken-0.tsv').read_text().splitlines()
assert len(bad)==len(expected)
wrong=[i for i,(r,t) in enumerate(zip(expected,bad)) if t.split('\t')[-1]!=r['expect']]
assert wrong and wrong[0]==0,wrong[:1]
print('broken EXPECTED FAIL at',wrong[0])
for phase,s in out['serial'].items():
    o=out['overlap'][phase]
    print(phase, f"{s['seconds']*1000:.3f} -> {o['seconds']*1000:.3f} ms, reduction {(1-o['seconds']/s['seconds'])*100:+.2f}%, polls {s['polls']} -> {o['polls']}")
(p/'summary.json').write_text(json.dumps(out,indent=2)+'\n')
