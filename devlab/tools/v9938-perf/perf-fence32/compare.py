"""Compare PERF-32 to PERF-31 on matched native route and cached successors."""
import importlib.util
import json
from pathlib import Path
import statistics
import sys

def load(d):
    spec=importlib.util.spec_from_file_location(d.name,d/'validate.py')
    m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m);return m

def gaps(m, name):
    """Match only same-tick successor commands that use a cached descriptor."""
    rows=m.read(name);ov={};st={};last=None
    for x in rows:
        if x['event']=='complete':
            last=x
        elif x['event']=='submit':
            if last and x['vb']==last['vb'] and x['busy']==last['busy']==2 and x['phase']==last['phase'] and x['ovidx']==last['ovidx']+1 and x['ovidx']<x['prebuilt']:
                key=(x['vb'],x['phase'],x['ovidx'],last['op'],x['op'],x['ovpage'],x['ovcoarse'],m.oldxy(x),m.newxy(x),x['merge_mask'])
                ov[key]=1000*(x['time']-last['time'])
            elif last and x['vb']==last['vb'] and x['busy']==last['busy']==1 and x['part']==last['part']+1 and x['part']<x['streambuilt']:
                key=(x['vb'],x['part'],x['line'],x['height'],x['source'],x['victim'],x['target'],tuple(x['pa'+str(i)] for i in range(x['patchcount'])))
                st[key]=1000*(x['time']-last['time'])
            last=None
    return ov,st

def compare(base,cur):
    a=load(base);b=load(cur)
    assert a.signature('multi-ntsc')==b.signature('multi-ntsc')
    old=json.loads((base/'results.json').read_text());new=json.loads((cur/'results.json').read_text())
    out={'baseline_commit':'0ee6967cbc9f4c3a5bc055098a73f155a953783b','native_route_ticks':1800,'identical_native_route':True,'matched_cached_successors':{}}
    for label,x,y in zip(('bitmap','stream'),gaps(a,'multi-ntsc'),gaps(b,'multi-ntsc')):
        k=x.keys()&y.keys()
        u=statistics.mean(x[t] for t in k);w=statistics.mean(y[t] for t in k)
        out['matched_cached_successors'][label]={'count':len(k),'previous_mean_ms':round(u,9),'current_mean_ms':round(w,9),'reduction_percent':round(100*(1-w/u),6)}
    for label in ('multi-ntsc','multi-pal','multi-ascii8','edges'):
        x,y=old[label],new[label]
        out[label]={k:[x[k],y[k]] for k in ('physical_commands','min_early_to_vblank_ms','min_stream_to_vblank_ms','min_predeadline_margin_ms')}
        assert x['op_counts']==y['op_counts']
    return out

if __name__=='__main__':
    base=Path(sys.argv[1]).resolve();cur=Path(__file__).resolve().parent
    result=compare(base,cur)
    (cur/'comparison.json').write_text(json.dumps(result,indent=2)+'\n')
    print(json.dumps(result,indent=2))
