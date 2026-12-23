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
scenes={k:[objects(g,k) for g in range(61)] for k in ('sparse','overlap','dense')}
(p/'scene.json').write_text(json.dumps(scenes)+'\n')
for profile,frames in scenes.items():
    out=['raw_scene:']
    for obs in frames:
        for x,y,w,h,c in obs+[(0,0,0,0,0)]*(3-len(obs)):
            out.append(f'    defw {x&65535},{y&65535},{w},{h}')
            out.append(f'    defb {17*c}')
    (p/f'{profile}_raw.inc').write_text('\n'.join(out)+'\n')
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
