"""Generate original moving rectangles and exact tile recipes; no game content."""
from pathlib import Path
import json
p=Path(__file__).parent
W,H=256,212
def objects(g,profile):
    # All horizontal boundaries even (HMMV packed pixels); negative/outside positions intentional.
    if profile=='sparse':
        return [(-24+(g*6)%304,20+(g*3)%160,32,28,5),(100,70,42,38,10)]
    if profile=='overlap':
        return [(-24+(g*8)%304,-20+(g*5)%248,64,48,5),(210-(g*6)%280,80+(g*2)%70,70,56,10),(80+(g*2)%80,60,54,70,13)]
    return [(-32+(g*14)%320,-25+(g*7)%260,120,100,5),(220-(g*10)%320,60+(g*4)%130,100,90,10),(30+(g*4)%180,20+(g*3)%160,90,80,13)]
def intersect(obj,bounds):
    x,y,w,h,c=obj; l,t,r,b=bounds
    a=max(l,x);z=max(t,y);q=min(r,x+w);u=min(b,y+h)
    return (a,z,q-a,u-z,c) if a<q and z<u else None
def recipes(profile):
    # Pointer identities are exact command recipes, not hashes; no alias across cells.
    pool={}; full=[]; dirty=[]; frames=[]
    def add(ops):
        key=tuple(ops)
        if key not in pool:pool[key]=len(pool)
        return pool[key]
    for g in range(61):
        obs=objects(g,profile);frames.append(obs)
        base=[(0,0,256,212,1)]
        base+= [q for o in obs if (q:=intersect(o,(0,0,W,H)))]
        full.append([add(base)])
        a=[]
        for y in range(0,H,53):
            for x in range(0,W,64):
                bounds=(x,y,x+64,y+53)
                ops=[(x,y,64,53,1)]
                ops+=[q for o in obs if (q:=intersect(o,bounds))]
                a.append(add(ops))
        dirty.append(a)
    out=[]
    # ROM remains <= 16 KiB; choose the recipe table per variant, compact only used recipes.
    for mode,table in [('full',full),('dirty',dirty)]:
        used={i for row in table for i in row}
        out=['scene:']+['    defw '+','.join('rec_'+str(i) for i in row) for row in table]
        for ops,i in pool.items():
            if i not in used:continue
            out.append(f'rec_{i}:')
            out.append(f'    defb {len(ops)}')
            for x,y,w,h,c in ops:
                out.append(f'    defb {x},{y},{w%256},{w//256},{h},{17*c}')
        (p/f'{profile}_{mode}.inc').write_text('\n'.join(out)+'\n')
    out=['scene:']+['    defw '+','.join('rec_'+str(i) for i in row) for row in dirty]
    out+=['full_scene:']+['    defw '+','.join('rec_'+str(i) for i in row) for row in full]
    for ops,i in pool.items():
        out.append(f'rec_{i}:')
        out.append(f'    defb {len(ops)}')
        for x,y,w,h,c in ops:out.append(f'    defb {x},{y},{w%256},{w//256},{h},{17*c}')
    (p/f'{profile}_adaptive.inc').write_text('\n'.join(out)+'\n')
    return frames
scenes={k:recipes(k) for k in ('sparse','overlap','dense')}
(p/'scene.json').write_text(json.dumps(scenes)+'\n')
# Pixel-pair oracle: independent per-pixel coverage, last object wins.
# Do not reuse the recipe clipping/intersection function.
for profile,frames in scenes.items():
    with (p/f'{profile}.bin').open('wb') as out:
        for obs in frames:
            buf=bytearray([17])*(128*212)
            for x,y,w,h,c in obs:
                for yy in range(212):
                    if y<=yy<y+h:
                        for xx in range(0,256,2):
                            if x<=xx<x+w:
                                buf[yy*128+xx//2]=17*c
            out.write(buf)
