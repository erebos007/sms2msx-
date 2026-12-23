"""Inject unsafe zone-order drawing into the entirely offscreen transaction."""
from pathlib import Path
import tempfile, subprocess, shutil, os, sys, json
import validate as v
p=Path(__file__).resolve().parent
out=p/'wrong-order';out.mkdir(exist_ok=True)
if '--run' in sys.argv:
    with tempfile.TemporaryDirectory(prefix='perf37-order-',dir=p.parent) as temp:
        t=Path(temp)
        for f in ('scroll.asm','assets.py','pack_ascii8.py','probe.tcl','validate.py','run.sh'):
            shutil.copyfile(p/f,t/f)
        src=t/'scroll.asm';s=src.read_text()
        start=s.index('plan_global:\n');end=s.index('    ld a,c\n    ld (COST_EARLY),a',start)
        src.write_text(s[:start]+'''plan_global:
    xor a
    ld (PLAN_ZONE),a
    call plan_zone
    push bc
    ld a,1
    ld (PLAN_ZONE),a
    call plan_zone
    pop de
    ld a,c
    add a,e
    ld c,a
'''+s[end:])
        run=t/'run.sh';s=run.read_text();start=s.index('if [[ "${1:-}" == "--cross" ]]');end=s.index('if [[ "${1:-}" == "--full" ]]',start)
        run.write_text(s[:start]+'''if [[ "${1:-}" == "--cross" ]]; then
 build cross -DNTSC -DCROSS_SWEEP
 run cross 305 cross
 exit 0
fi
'''+s[end:])
        env=dict(os.environ,DEVENV=os.environ.get('DEVENV',str(p.parent/'DevEnv-v1.1')))
        with (out/'run.log').open('w') as log:
            subprocess.run(['bash','run.sh','--cross'],cwd=t,env=env,stdout=log,stderr=subprocess.STDOUT,check=True)
        for f in ('cross.tsv','cross.rom','cross.map','cross.log','cross-147.bin'):
            shutil.copyfile(t/'output'/f,out/f)
d=p/'output'/'wrong-order.tsv';shutil.copyfile(out/'cross.tsv',d)
try:
    r=v.read('wrong-order')
    plan=next(x for x in r if x['event']=='plan' and x['costmode']==8)
    ops=[plan[f'oa{i}'] for i in range(plan['ovcount'])]
    assert ops==[12,13,2,10],ops
    failures=[x for x in r if not x['cacheok']]
    assert failures and failures[0]['ovtick']==146 and failures[0]['event']=='ovdone',[(x['vb'],x['event']) for x in failures[:5]]
    result={'tick':146,'unsafe_ops':ops,'first_cache_failure':failures[0]['event'],'native_signature_identical':v.signature('wrong-order')==v.signature('cross')}
    good=(p/'output/cross-147.bin').read_bytes();bad=(out/'cross-147.bin').read_bytes()
    assert len(good)==len(bad)==27392 and good[27136:]==bad[27136:]
    changed=[i for i,(a,b) in enumerate(zip(good[:27136],bad[:27136])) if a!=b]
    pixels=sum((good[i]>>4!=bad[i]>>4)+(good[i]&15!=bad[i]&15) for i in changed)
    assert changed and all(112<=i//128<120 and 80<=i%128<88 for i in changed)
    result.update(changed_bitmap_bytes=len(changed),changed_pixels=pixels,affected_rows=[min(changed)//128,max(changed)//128])
    (out/'results.json').write_text(json.dumps(result,indent=2)+'\n');print(result)
finally:
    d.unlink()
