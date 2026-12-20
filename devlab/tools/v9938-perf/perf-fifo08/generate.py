"""Generate periodic PAL line schedules. One event per 262 scanlines on average."""
from pathlib import Path
import json
p=Path(__file__).parent
N=313
PERIOD=313
STEP=262
TOTAL=N*STEP
def reachable(t):return t%PERIOD<=255
def nearest(t):
    return min((u for u in range(t-40,t+41) if reachable(u)),key=lambda u:(abs(u-t),u))
ideal=[i*STEP for i in range(N+1)]
naive=[nearest(t) for t in ideal]
# Minimize worst interval error, then total squared interval error, then phase error.
# Force exact period closure and bound absolute phase error to 32 scanlines.
def optimize(cap,guard=False):
    prev={0:(0,0,[])}
    for i in range(1,N+1):
        poss=[0] if i==N else [e for e in range(-32,33) if reachable(ideal[i]+e) and (not guard or not 207<=(ideal[i]+e)%PERIOD<=218)]
        nxt={}
        for e in poss:
            choices=[(v[0]+(e-old)**2,v[1]+e**2,v[2]+[e]) for old,v in prev.items() if abs(e-old)<=cap]
            if choices:nxt[e]=min(choices,key=lambda v:v[:2])
        prev=nxt
        if not prev:return None
    return [t+e for t,e in zip(ideal,[0]+prev[0][2])] if 0 in prev else None
opt=None
for bound in range(33):
    opt=optimize(bound)
    if opt is not None:break
assert opt is not None
nominal=[0,255,313+209,2*313+157,3*313+104,4*313+52,5*313]
guarded=None
for bound in range(33):
    guarded=optimize(bound,True)
    if guarded is not None:break
assert guarded is not None
schedules={'nearest':naive,'optimized':opt,'guarded':guarded,'nominal':nominal}
out={}
for name,ts in schedules.items():
    lines=[t%PERIOD for t in ts]
    # R19 reprogramming immediate after IRQ: next larger line in same frame,
    # lower/equal line on next frame. Verify every transition including wrap.
    for a,b,x,y in zip(ts,ts[1:],lines,lines[1:]):
        assert b-a==(y-x)%PERIOD or b-a==PERIOD and y==x,(name,a,b,x,y)
    intervals=[b-a for a,b in zip(ts,ts[1:])]
    out[name]=dict(events=len(ts)-1,period_lines=ts[-1],min_delta=min(intervals),max_delta=max(intervals),mean_delta=ts[-1]/(len(ts)-1),max_phase_error=max(abs(t-i*STEP) for i,t in enumerate(ts)) if name!='nominal' else None,lines=lines[:-1],times=ts)
    (p/f'{name}.inc').write_text('schedule:\n'+'\n'.join('defb '+','.join(map(str,lines[:-1][i:i+24])) for i in range(0,len(lines)-1,24))+'\n')
    print(name,out[name]['events'],min(intervals),max(intervals),out[name]['max_phase_error'])
(p/'schedules.json').write_text(json.dumps(out,indent=2)+'\n')

# Independent reference of number of events between consecutive VBlanks.
# Anchor at VBlank; first line 0 occurs in next visible frame.
quota=[]
for i in range(262):
    lo=212+(i-1)*PERIOD
    hi=212+i*PERIOD
    quota.append(sum(lo<=t<hi for t in guarded[:-1]))
assert sum(quota)==313 and set(quota)=={1,2}
(p/'quota.inc').write_text('quota:\n'+'\n'.join('defb '+','.join(map(str,quota[i:i+24])) for i in range(0,len(quota),24))+'\n')
(p/'quota.json').write_text(json.dumps(quota)+'\n')
print('quota',len(quota),sum(quota))
