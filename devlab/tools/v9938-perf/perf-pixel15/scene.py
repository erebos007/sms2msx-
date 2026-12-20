"""Independent state recurrence and per-pixel coverage for original synthetic scenes."""
from pathlib import Path
import json,struct
p=Path(__file__).parent
initial={
 'sparse':[(-20,25,32,28,5),(100,70,42,38,10),(196,155,0,20,13)],
 'overlap':[(-20,-15,64,48,5),(220,80,70,56,10),(80,60,54,70,13)],
 'dense':[(-32,-25,120,100,5),(220,60,100,90,10),(30,20,90,80,13)]}
vel={'sparse':[(6,3),(0,0),(-2,1)],'overlap':[(8,5),(-6,2),(2,0)],'dense':[(14,7),(-10,4),(4,3)]}
initial["mixed"]=initial["sparse"]
vel["mixed"]=vel["sparse"]
scenes={}
edge_states=[
 [(254,211,2,1,5),(-2,-1,2,1,10),(0,0,0,212,13)],
 [(-16,-10,288,232,5),(256,0,2,10,10),(0,212,32,1,13)],
 [(62,52,4,2,5),(190,158,4,2,10),(0,0,256,0,13)],
 [(-100,0,10,10,5),(256,212,2,1,10),(0,0,0,212,13)]
]
for profile,start in list(initial.items())+[('edge',edge_states[0])]:
    state=[list(o) for o in start]
    frames=[[o[:] for o in state]]
    for g in range(1,61):
        if profile=='edge':
            frames.append([list(o) for o in edge_states[(g//8)%4]])
            continue
        sign=-1 if g&32 else 1
        for o,(dx,dy) in zip(state,vel[profile]):
            o[0]+=sign*dx;o[1]+=sign*dy
        state[2][4]=13 if g&8 else 7
        if profile in ('sparse','mixed'):
            state[2][2]=24 if g&16 else 0
        if profile=="mixed":
            state[0][2:4]=[96,84] if g&16 else [32,28]
            state[1][2:4]=[126,116] if g&16 else [42,38]
            state[2][2:4]=[94,60] if g&16 else [0,20]
        frames.append([o[:] for o in state])
    scenes[profile]=frames
odd_edge=[[(255,211,1,1,5),(-1,-1,2,2,10),(0,0,0,212,13)],[(-15,-10,288,232,5),(255,0,2,10,10),(0,212,33,1,13)],[(63,52,3,2,5),(191,158,3,2,10),(0,0,256,0,13)],[(-99,0,10,10,5),(256,212,3,1,10),(0,0,0,212,13)]]
scenes["oddedge"]=[odd_edge[(g//8)%4] for g in range(61)]
for profile in ("sparse","mixed"):
    frames=[]
    for g,obs in enumerate(scenes[profile]):
        o=[list(v) for v in obs]
        if g:
            o[0][0]=(o[0][0]&~1)|(g&1);o[0][2]=(o[0][2]&~1)|((g>>1)&1)
            o[1][0]|=1;o[1][2]|=1;o[2][0]|=1
            if o[2][2]:o[2][2]|=1
        frames.append(o)
    scenes["odd"+profile]=frames
for profile,frames in scenes.items():
    with (p/f'{profile}.raw').open('wb') as out, (p/f'{profile}.bin').open('wb') as pix:
        for obs in frames:
            buf=bytearray([17])*(128*212)
            for x,y,w,h,c in obs:
                out.write(struct.pack('<hhHHB',x,y,w,h,17*c))
                for yy in range(212):
                    if y<=yy<y+h:
                        for xx in range(max(0,x),min(256,x+w)):
                            off=yy*128+xx//2
                            if xx&1:buf[off]=(buf[off]&240)|c
                            else:buf[off]=(buf[off]&15)|(c<<4)
            pix.write(buf)
(p/'scene.json').write_text(json.dumps(scenes)+'\n')
