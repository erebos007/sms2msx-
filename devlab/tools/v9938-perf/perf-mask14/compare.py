"""Compare same-workload metrics and matched admitted generation pairs."""
from pathlib import Path
import json,sys,statistics
p=Path(__file__).parent
baseline=Path(sys.argv[1]) if len(sys.argv)>1 else p.parent/'perf-module13'
old=json.loads((baseline/'results.json').read_text())['cases']
new=json.loads((p/'results.json').read_text())['cases']
def pairs(path):
    pages=[None,None]; pending=None; result={}
    for line in path.read_text().splitlines():
        r=line.split('\t');ev=r[0];page=int(r[12]);gen=int(r[13])
        if ev=='prepbegin':pending=(pages[page],gen,float(r[1]))
        elif ev=='prepend':
            before,g,t=pending
            result[(before,g)]=(float(r[1])-t)*1000
        elif ev=='ready':pages[page]=gen
    return result
report={}
for name,a in old.items():
    if name not in new or name in ('relocated','invalidate','clustered'):continue
    b=new[name];x=pairs(baseline/'output'/f'{name}.tsv');y=pairs(p/'output'/f'{name}.tsv');shared=x.keys()&y.keys()
    # Deterministic order for exact reproducibility.
    shared=sorted(shared,key=lambda k:(-1 if k[0] is None else k[0],k[1]))
    report[name]={'baseline_fps':a['effective_presentations_per_s'],'candidate_fps':b['effective_presentations_per_s'],
      'baseline_mean_ms':a['mean_prep_ms'],'candidate_mean_ms':b['mean_prep_ms'],
      'matched_admissions':len(shared),'matched_mean_baseline_ms':round(statistics.mean(x[k] for k in shared),6),
      'matched_mean_candidate_ms':round(statistics.mean(y[k] for k in shared),6)}
(p/'comparison.json').write_text(json.dumps(report,indent=2)+'\n')
for name,v in report.items():print(name, v['matched_admissions'],v['matched_mean_baseline_ms'],v['matched_mean_candidate_ms'])
