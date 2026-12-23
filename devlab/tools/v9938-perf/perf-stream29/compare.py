#!/usr/bin/env python3
"""Compare same-geometry stream submission gaps against PERF-28 (not FPS)."""
import argparse
import json
import statistics
from pathlib import Path

p=argparse.ArgumentParser()
p.add_argument('baseline',type=Path,help='PERF-28 directory containing output/')
p.add_argument('candidate',type=Path,nargs='?',default=Path(__file__).parent)
a=p.parse_args()
def load(path,new):
    namespace={'__file__':str(path.resolve()/'validate.py')}
    # Reuse each trace's own schema, without rerunning its qualification.
    exec((path/'validate.py').read_text().split('report={}')[0],namespace)
    return namespace
def records(rows,current):
    previous=None; pairs={}
    for r in rows:
        if r['event']=='band':previous=None
        if r['event']=='complete' and r['busy']==1:previous=r
        elif r['event']=='submit' and r['busy']==1 and r['part']>0:
            assert previous and previous['part']+1==r['part']
            fields='vb victim target source builddir line height part patchcount patch0 patch1 patch2 patch3'.split()
            # Ignore unused patch bytes; these can be stale by design.
            key=tuple(r[k] for k in fields[:9])+tuple(r[f'patch{i}'] for i in range(r['patchcount']))
            assert key not in pairs
            pairs[key]=(1000*(r['time']-previous['time']), current and r['part']<r['streambuilt'])
    return pairs
def stats(v):
    return {'count':len(v),'mean_ms':round(statistics.mean(v),6),'max_ms':round(max(v),6)} if v else {'count':0}
base=load(a.baseline,False)
candidate=load(a.candidate,True)
result={}
for name in ['multi-ntsc','multi-pal','multi-ascii8','edges','control-ntsc']:
    b=records(base['read'](name),False);c=records(candidate['read'](name),True)
    result[name]={}
    for kind in (True,False):
        keys=[key for key,v in c.items() if key in b and v[1]==kind]
        result[name]['cached' if kind else 'fallback']={
            'perf28':stats([b[k][0] for k in keys]),
            'perf29':stats([c[k][0] for k in keys]),
            'saved':stats([b[k][0]-c[k][0] for k in keys])}
print(json.dumps(result,indent=2))
