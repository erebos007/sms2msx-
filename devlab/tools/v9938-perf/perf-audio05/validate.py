import json, statistics, hashlib, math
from pathlib import Path
p=Path(__file__).parent
schedules=json.loads((p/'schedules.json').read_text())
out={}
for name in ('nearest','optimized','nominal','ntsc','stress','stress_ntsc','scroll','guarded_scroll','broken','broken_scroll'):
    rows=[r.split('\t') for r in (p/f'{name}.tsv').read_text().splitlines()]
    frames=[r for r in rows if r[0]=='frame']; ticks=[r for r in rows if r[0]=='line']
    assert 530<=len(frames)<=532 and rows[-1][0]=='done',(name,len(frames),rows[-1])
    assert [int(r[3]) for r in ticks]==list(range(1,len(ticks)+1))
    assert all(int(r[8])==int(r[3])%16 and r[7]=='0' for r in ticks)
    line_s=statistics.median(float(b[1])-float(a[1]) for a,b in zip(frames[1:],frames[2:]))/(262 if name in ('ntsc','stress_ntsc') else 313)
    ideal_delta=262
    key='optimized' if name in ('stress','broken','scroll','broken_scroll') else 'guarded' if name=='guarded_scroll' else name
    lines=[0] if name in ('ntsc','stress_ntsc') else schedules[key]['lines']
    times=[0,262] if name in ('ntsc','stress_ntsc') else schedules[key]['times']
    expect=[b-a for a,b in zip(times,times[1:])]
    if name!='broken_scroll':assert all((int(r[4])+int(r[9]))%256==int(r[5]) for r in ticks),name
    assert [int(r[4]) for r in ticks]==[lines[i%len(lines)] for i in range(len(ticks))],name
    dt=[float(b[1])-float(a[1]) for a,b in zip(ticks,ticks[1:])]
    # One line tolerance handles bounded IRQ dispatch jitter; detect missing/duplicated IRQ.
    residual=[abs(t/line_s-expect[i%len(expect)]) for i,t in enumerate(dt)]
    if name=='scroll':
        assert len(ticks)<300,(name,len(ticks))
        print(name,'EXPECTED FAIL unguarded scroll lost cadence',len(ticks));out[name]=dict(expected_fail=True,ticks=len(ticks));continue
    if name in ('broken','broken_scroll'):
        assert max(residual)>3,(name,max(residual))
        print(name,'EXPECTED FAIL max residual lines',max(residual));out[name]=dict(expected_fail=True,max_residual_lines=max(residual));continue
    assert max(residual)<3,(name,max(residual),[(i,dt[i]/line_s,expect[i%len(expect)]) for i,x in enumerate(residual) if x>=3][:5])
    assert len(ticks)>500,(name,len(ticks))
    ncycle=len(expect)
    cycle=[float(ticks[i+ncycle][1])-float(ticks[i][1]) for i in range(len(ticks)-ncycle)]
    commands=[r for r in rows if r[0]=='cmd']
    if name.startswith('stress') or name=='guarded_scroll':
        assert len(commands)>200 and all(r[7]=='0' and r[8]=='1' and r[4]==r[5] for r in commands),(name,len(commands))
    d=dict(commands=len(commands),ticks=len(ticks),frames=len(frames),line_us=line_s*1e6,min_ms=min(dt)*1000,max_ms=max(dt)*1000,mean_ms=statistics.mean(dt)*1000,rate_hz=1/statistics.mean(dt),worst_jitter_ms=max(abs(v-262*line_s) for v in dt)*1000,cycle_rate_hz=ncycle/statistics.mean(cycle),max_residual_lines=max(residual),sha256=hashlib.sha256((p/f'{name}.rom').read_bytes()).hexdigest())
    out[name]=d
    print(name,d)
(p/'summary.json').write_text(json.dumps(out,indent=2)+'\n')
