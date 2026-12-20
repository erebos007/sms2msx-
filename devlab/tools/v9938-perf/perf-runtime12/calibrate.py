"""Fit observed PERF-11 submit-to-observed-complete time, not physical CE."""
from pathlib import Path
import math,sys,statistics
root=Path(sys.argv[1]) if len(sys.argv)>1 else Path('../perf-rect11/output')
for work in (64,256):
    points=[]
    for p in sorted(root.glob(f'*_w{work}.tsv')):
        t=None
        for line in p.read_text().splitlines():
            r=line.split('\t')
            if r[0]=='submit':t=float(r[1])
            if r[0]=='cmd':
                w,h=map(int,r[42:44])
                points.append((w*h,(float(r[1])-t)*1000))
    x=statistics.mean(a for a,b in points);y=statistics.mean(b for a,b in points)
    slope=sum((a-x)*(b-y) for a,b in points)/sum((a-x)**2 for a,b in points)
    intercept=y-slope*x
    rmse=math.sqrt(statistics.mean((intercept+slope*a-b)**2 for a,b in points))
    print(work,len(points),f'intercept_ms={intercept:.6f}',f'ms_per_pixel={slope:.8f}',f'equivalent_pixels={intercept/slope:.3f}',f'rmse_ms={rmse:.6f}')
