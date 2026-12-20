from pathlib import Path
import statistics,json
p=Path(__file__).parent
out={}
for hz in (50,60):
    for line in (0,52,104,156,192,208,212,240,250,255):
        rows=[r.split('\t') for r in (p/f'sweep-{hz}-{line}.tsv').read_text().splitlines()]
        f=[float(r[1]) for r in rows if r[0]=='frame'];l=[float(r[1]) for r in rows if r[0]=='line']
        assert len(f)==16 and rows[-1][0]=='done',(hz,line,rows[-1])
        period=statistics.mean(b-a for a,b in zip(f[1:],f[2:]))
        phase=[(t-f[1])%period for t in l[2:-2]]
        result=dict(frames=len(f),lines=len(l),period_ms=period*1000,phase_ms=statistics.median(phase)*1000 if phase else None,line_intervals_ms=[round((b-a)*1000,5) for a,b in zip(l,l[1:])])
        out[f'{hz}-{line}']=result
        print(hz,line,len(l),round(period*1000,5),round(result['phase_ms'],5) if phase else '-',result['line_intervals_ms'][1:4])
(p/'sweep.json').write_text(json.dumps(out,indent=2)+'\n')
