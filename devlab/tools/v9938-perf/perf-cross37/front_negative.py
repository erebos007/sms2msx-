"""Inject an incompatible visible-page request at tick 112; require safe recovery."""
from pathlib import Path
import tempfile, subprocess, shutil, os, sys, json
import validate as v
p=Path(__file__).resolve().parent
out=p/'front-negative'
out.mkdir(exist_ok=True)
old="""    cp 64
    jr c,pair_route_done
IFDEF REVISIT_SWEEP"""
new="""    cp 64
    jr c,pair_route_done
    cp 112
    jr z,pair_route_done
IFDEF REVISIT_SWEEP"""
if '--run' in sys.argv:
    with tempfile.TemporaryDirectory(prefix='perf35-front-',dir=p.parent) as temp:
        t=Path(temp)
        for f in ('scroll.asm','assets.py','pack_ascii8.py','probe.tcl','validate.py','run.sh'):
            shutil.copyfile(p/f,t/f)
        src=t/'scroll.asm'
        s=src.read_text();assert s.count(old)==1
        src.write_text(s.replace(old,new))
        env=dict(os.environ,DEVENV=os.environ.get('DEVENV',str(p.parent/'DevEnv-v1.1')))
        with (out/'run.log').open('w') as log:
            subprocess.run(['bash','run.sh','--pair'],cwd=t,env=env,stdout=log,stderr=subprocess.STDOUT,check=True)
        for f in ('pair.tsv','pair.rom','pair.log','pair.map'):
            shutil.copyfile(t/'output'/f,out/f)
dest=p/'output'/'front-negative.tsv'
shutil.copyfile(out/'pair.tsv',dest)
try:
    r=v.read('front-negative')
    assert v.signature('front-negative')==v.signature('revisit')
    reject=[x for x in r if x['event']=='costreject']
    assert len(reject)==1 and reject[0]['vb']==112
    x=reject[0]
    assert x['ovpage']==x['front']==x['ovfront'] and x['earlyline']==x['presplit']==120
    assert x['costearly']==124 and not x['active'] and not x['busy'] and not x['ovpending']
    assert not any(x['event'] in ('ovbegin','ovdone') and x['ovtick']==112 for x in r)
    assert all(x['cacheok']==x['sourcesok']==x['special']==1 and not x['ovfault'] and not x['holdcache'] for x in r)
    assert any(x['event']=='ovdone' and x['vb']==115 for x in r)
    assert r[-1]['vb']==305 and r[-1]['event']=='end'
    result={'reject_tick':112,'front':x['front'],'earlyline':x['earlyline'],'cost_early':x['costearly'],'recovered_at':115,'native_signature_identical':True}
    (out/'results.json').write_text(json.dumps(result,indent=2)+'\n')
    print(json.dumps(result))
finally:
    dest.unlink()
