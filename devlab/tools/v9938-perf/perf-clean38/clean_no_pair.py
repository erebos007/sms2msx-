"""Disable composite only for the clean high-seam stage at tick 96."""
from pathlib import Path
import tempfile, subprocess, shutil, os, sys, json
import validate as v
p=Path(__file__).resolve().parent
out=p/'clean-no-pair';out.mkdir(exist_ok=True)
if '--run' in sys.argv:
    with tempfile.TemporaryDirectory(prefix='perf38-no-pair-',dir=p.parent) as temp:
        t=Path(temp)
        for f in ('scroll.asm','assets.py','pack_ascii8.py','probe.tcl','validate.py','run.sh'):
            shutil.copyfile(p/f,t/f)
        src=t/'scroll.asm';s=src.read_text()
        old='plan_pair:\n    ld (hl),13'
        new='''plan_pair:
    push hl
    ld hl,(OVTICK)
    ld a,h
    or a
    jr nz,pair_once_normal
    ld a,l
    cp 96
pair_once_normal:
    pop hl
    jr z,plan_draw_regular
    ld (hl),13'''
        # High-byte nonzero branch leaves Z clear; the one-shot is tick 96 only.
        assert s.count(old)==1;src.write_text(s.replace(old,new))
        env=dict(os.environ,DEVENV=os.environ.get('DEVENV',str(p.parent/'DevEnv-v1.1')))
        with (out/'run.log').open('w') as log:
            subprocess.run(['bash','run.sh','--pair'],cwd=t,env=env,stdout=log,stderr=subprocess.STDOUT,check=True)
        for f in ('pair.tsv','pair.rom','pair.map','pair.log','pair-97.bin'):
            shutil.copyfile(t/'output'/f,out/f)
d=p/'output'/'clean-no-pair.tsv';shutil.copyfile(out/'pair.tsv',d)
try:
    r=v.read('clean-no-pair')
    assert all(x['cacheok']==x['sourcesok']==x['special']==1 and not x['ovfault'] and not x['ovdrops'] and not x['rejects'] and not x['costrejects'] for x in r)
    assert v.signature('clean-no-pair')==v.signature('pair')
    plan=next(x for x in r if x['event']=='plan' and x['vb']==96)
    ops=[plan[f'oa{i}'] for i in range(plan['ovcount'])]
    assert ops==[8,9,10] and plan['costmode']==8 and plan['costearly']==144 and not plan['ovoldvalid']
    done=next(x for x in r if x['event']=='ovdone' and x['vb']==96)
    tick=next(x for x in r if x['event']=='tick' and x['vb']==97)
    assert tick['time']>done['time']
    assert (out/'pair-97.bin').read_bytes()==(p/'output/pair-97.bin').read_bytes()
    result={'tick':96,'cost':144,'ops':ops,'margin_ms':round(1000*(tick['time']-done['time']),6),'pixel_and_sat_capture_identical':True,'native_signature_identical':True}
    (out/'results.json').write_text(json.dumps(result,indent=2)+'\n');print(result)
finally:
    d.unlink()
