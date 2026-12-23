"""Disable only pair selection, run the same producer and verify safe rejection."""
from pathlib import Path
import tempfile, subprocess, shutil, os, sys, json
import validate as v
p=Path(__file__).resolve().parent
out=p/'counterfactual'
out.mkdir(exist_ok=True)
old="""plan_pair:
    ld (hl),13
    inc hl
    ld a,60
    call plan_add_cost
    ld a,(PLAN_ZONE)
    cp 2
    ret nz
    ld d,10
    ld a,(ACT_Y+2)
    jr plan_draw_emit
"""
if '--run' in sys.argv:
    with tempfile.TemporaryDirectory(prefix='perf34-counter-',dir=p.parent) as temp:
        t=Path(temp)
        for f in ('scroll.asm','assets.py','pack_ascii8.py','probe.tcl','validate.py','run.sh'):
            shutil.copyfile(p/f,t/f)
        src=t/'scroll.asm'
        s=src.read_text();assert s.count(old)==1
        src.write_text(s.replace(old,'plan_pair:\n    jr plan_draw_regular\n'))
        env=dict(os.environ,DEVENV=os.environ.get('DEVENV',str(p.parent/'DevEnv-v1.1')))
        with (out/'run.log').open('w') as log:
            subprocess.run(['bash','run.sh','--pair'],cwd=t,env=env,stdout=log,stderr=subprocess.STDOUT,check=True)
        for f in ('pair.tsv','pair.rom','pair.log','pair.map'):
            shutil.copyfile(t/'output'/f,out/f)
# Use the same independent event decoder, without copying its 183-column schema.
positive=v.signature('pair')
# read() expects output subdirectory. A verified local link is not necessary:
# redirect its module root for this isolated trace only.
v.p=out.parent
trace=out/'pair.tsv'
dest=p/'output'/'pair-counter.tsv'
shutil.copyfile(trace,dest)
r=v.read('pair-counter')
assert v.signature('pair-counter')==positive
reject=[x for x in r if x['event']=='costreject']
ticks=list(range(80,112,2))
assert [x['vb'] for x in reject]==ticks
assert all(x['costearly']==124 and x['earlyline']==120 and not x['active'] and not x['busy'] for x in reject)
assert not any(x['event'] in ('ovbegin','ovdone') and x['ovtick'] in ticks for x in r)
assert all(x['cacheok']==x['sourcesok']==x['special']==1 and not x['ovfault'] and not x['holdcache'] for x in r)
assert any(x['event']=='ovdone' and x['vb']==113 for x in r)
assert r[-1]['vb']==305 and r[-1]['event']=='end'
result={'rejected_ticks':ticks,'nominal_early_cost':124,'earlyline':120,'cap':208,'recovered_at':113,'native_signature_identical':True,'publications':sum(x['event']=='pub' for x in r)}
(out/'results.json').write_text(json.dumps(result,indent=2)+'\n')
print(json.dumps(result))
dest.unlink()
