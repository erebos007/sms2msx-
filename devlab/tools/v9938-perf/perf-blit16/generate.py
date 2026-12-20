"""Generate original test patterns and independent snapshot-copy oracle."""
from pathlib import Path
import itertools,json,struct
p=Path(__file__).parent
cases=[]
def add(name,sx,sy,dx,dy,w,h,flags=0):
    cases.append(dict(name=name,args=[sx,sy,dx,dy,w,h,flags]))
# Uniform parity coverage, narrow and wide, zero-transparent source mixed.
for sxpar,dxpar,w,flags in itertools.product(range(2),range(2),(1,2,3,4,7,16,31,64),(0,1,2)):
    add(f'parity_{sxpar}{dxpar}_{w}_{flags}',20+sxpar,520,100+dxpar,40,w,17,flags)
# Overlap directions, different and equal parity, across tile boundaries.
for ax,ay in itertools.product((-7,-2,0,2,7),(-5,0,5)):
    for flags in (0,1,2):
        add(f'overlap_{ax}_{ay}_{flags}',80,100,80+ax,100+ay,32,24,flags)
# Full width, last pixel, page boundary, big and exactly touching.
for name,args in [
 ('full_width',(0,512,0,0,256,212)),
 ('last_pixel',(255,1023,255,255,1,1)),
 ('full_height',(12,0,36,0,16,1024)),
 ('cross_page',(4,250,10,510,37,25)),
 ('touch_x',(2,32,34,32,32,32)),
 ('touch_y',(8,32,8,64,32,32)),
 ('last_row',(0,1023,0,511,256,1)),
 ('wide_odd',(1,700,1,20,255,19))]:
    for flags in (0,1,2):add(f'{name}_{flags}',*args,flags)
for name,args in [('zero_w',(0,0,0,0,0,1,0)),('zero_h',(0,0,0,0,1,0,0)),('src_oob',(255,0,0,0,2,1,0)),('dst_oob',(0,0,255,0,2,1,0)),('sy_oob',(0,1023,0,0,2,2,0)),('dy_oob',(0,0,0,1023,2,2,0)),('overflow',(65535,0,0,0,2,1,0)),('flag',(0,0,0,0,2,1,4))]:add(name,*args)
# Nibble values vary with x,y; color zero occurs regularly.
pixels=bytearray(256*1024)
for y in range(1024):
    for x in range(256):
        pixels[y*256+x]=(x*7+y*11+(x//3)^(y//5)^(y>>8))&15
def pack(a):return bytes((a[i]<<4)|a[i+1] for i in range(0,len(a),2))
initial=pack(pixels);(p/'initial.bin').write_bytes(initial)
def valid(a):
    sx,sy,dx,dy,w,h,f=a
    return w>0 and h>0 and not f&~3 and sx+w<=256 and dx+w<=256 and sy+h<=1024 and dy+h<=1024
def plan(a):
    if not valid(a):return []
    sx,sy,dx,dy,w,h,f=a
    overlap=max(sx,dx)<min(sx+w,dx+w) and max(sy,dy)<min(sy+h,dy+h)
    direction=((4 if dx>sx else 0)|(8 if dy>sy else 0)) if overlap else 0
    def cmd(x,z,n,op,di=direction):
        return [x+(n-1 if di&4 else 0),sy+(h-1 if di&8 else 0),z+(n-1 if di&4 else 0),dy+(h-1 if di&8 else 0),n,h,di,op]
    if f&1:return [cmd(sx,dx,w,0x98)]
    if f&2 or (sx^dx)&1 or (overlap and (sx|dx|w)&1):return [cmd(sx,dx,w,0x90)]
    if overlap:return [cmd(sx,dx,w,0xd0)]
    out=[]
    if sx&1:out.append(cmd(sx,dx,1,0x90));sx+=1;dx+=1;w-=1
    n=w//2*2
    if n:out.append(cmd(sx,dx,n,0xd0));sx+=n;dx+=n;w-=n
    if w:out.append(cmd(sx,dx,w,0x90))
    return out
# Full transaction oracle always from untouched source snapshot, independent of plan.
with (p/'expected.bin').open('wb') as out:
    for c in cases:
        a=c['args'];c['valid']=valid(a);c['plan']=plan(a)
        buf=bytearray(pixels)
        if c['valid']:
            sx,sy,dx,dy,w,h,f=a
            for y in range(h):
                for x in range(w):
                    v=pixels[(sy+y)*256+sx+x]
                    if not f&1 or v:buf[(dy+y)*256+dx+x]=v
        out.write(pack(buf))
# Independently audit each planned physical operation against snapshot-copy
# semantics, then compare the composed result to the transaction oracle.
with (p/'steps.bin').open('wb') as steps, (p/'expected.bin').open('rb') as final:
    for c in cases:
        buf=bytearray(pixels)
        for sx,sy,dx,dy,w,h,di,op in c['plan']:
            if di&4:sx-=w-1;dx-=w-1
            if di&8:sy-=h-1;dy-=h-1
            before=bytes(buf)
            for y in range(h):
                for x in range(w):
                    v=before[(sy+y)*256+sx+x]
                    if op!=0x98 or v:buf[(dy+y)*256+dx+x]=v
            steps.write(pack(buf))
        assert pack(buf)==final.read(131072),c['name']
(p/'cases.json').write_text(json.dumps(cases,indent=2)+'\n')
inc=[f'defc CASECOUNT={len(cases)}','cases:']
for c in cases:
    inc.append('    defw '+','.join(map(str,c['args'][:6])))
    inc.append('    defb '+str(c['args'][6]))
(p/'cases.inc').write_text('\n'.join(inc)+'\n')
print(len(cases),'cases',sum(c['valid'] for c in cases),'valid',sum(len(c['plan']) for c in cases),'commands')
