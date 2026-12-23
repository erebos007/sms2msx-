"""Verify actual command descriptors, CE, guard bytes, full VRAM, and timing."""
from pathlib import Path
import collections,json,hashlib,statistics
p=Path(__file__).parent
cases=json.loads((p/'cases.json').read_text())
report={}
for name in ('native','relocated','bad_dir','bad_trans'):
 rows=[l.split('\t') for l in (p/'output'/f'{name}.tsv').read_text().splitlines()]
 assert rows[-1][:2]==['done',str(len(cases))],name
 by=collections.defaultdict(list)
 for r in rows[:-1]:by[int(r[1])].append(r)
 fail=[];timing={};counts=collections.Counter();pixels=collections.Counter();calls=0
 for i,c in enumerate(cases):
    rs=by[i];expected=c['plan'];n=len(expected)
    assert [r[0] for r in rs]==['case','plan']+['before','submit','complete']*n+['final'],(name,i,rs)
    assert rs[1][3:]==[str(n),'1'] and rs[-1][4]=='1',(name,i)
    got=[list(map(int,r[3:])) for r in rs if r[0]=='before']
    ok=rs[-1][3]=='1' and all(r[5]=='1' for r in rs if r[0]=='complete')
    if got!=expected or not ok:fail.append(dict(index=i,name=c['name'],pixel_fail=not ok,plan_fail=got!=expected))
    t=0
    for j in range(n):
        before,submit,complete=rs[2+3*j:5+3*j]
        assert complete[4]=='1' and int(complete[3])>=1
        assert float(before[2])<=float(submit[2])<=float(complete[2])
        t+=(float(complete[2])-float(before[2]))*1000
        op=got[j][-1];counts[op]+=1;pixels[op]+=got[j][4]*got[j][5];calls+=1
    timing[c['name']]=round(t,6)
 if name in ('native','relocated'):assert not fail,(name,fail[:3])
 else:assert any(f['pixel_fail'] for f in fail),name
 report[name]=dict(cases=len(cases),valid=sum(c['valid'] for c in cases),invalid=sum(not c['valid'] for c in cases),commands=calls,op_counts=dict(counts),op_pixels=dict(pixels),failures=fail,timing_ms=timing,rom_sha256=hashlib.sha256((p/'output'/f'{name}.rom').read_bytes()).hexdigest())
 print(name,len(cases),'cases',calls,'commands',sum(f['pixel_fail'] for f in fail),'pixel failures',len(fail),'total failures')
native=report['native']['timing_ms']
for key in ('parity_00_64','parity_11_64','parity_01_64','full_width','wide_odd','overlap_2_0'):
 print(key,*(native[f'{key}_{i}'] for i in (0,1,2)))
(p/'results.json').write_text(json.dumps(report,indent=2)+'\n')
print('PASS: independent full-VRAM oracle and descriptor oracle, both negative controls detected.')
