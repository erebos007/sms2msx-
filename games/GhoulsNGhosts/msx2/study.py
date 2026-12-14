from PIL import Image
from zipfile import ZipFile
from pathlib import Path
from collections import Counter
import os
z=ZipFile(os.environ['STUDY'])
def rows(name):
    im=Image.open(z.open('two_ink_per_line/'+name)).convert('RGBA')
    assert im.size==(8,16)
    for y in range(16):
        row=[im.getpixel((x,y)) for x in range(8)]
        assert all(p[3] in (0,255) for p in row)
        yield [p[:3] if p[3] else None for p in row]
def layers(row):
    counts=Counter(p for p in row if p)
    assert len(counts)<=2
    for p in list(sorted(counts,key=counts.get,reverse=True))+[None]*(2-len(counts)):
        yield p,sum(128>>x for x,v in enumerate(row) if v and v==p)
def adapt(zone,pattern,inks):
    pal=bytes.fromhex('0000770755050500750770077005500272050005000257022500700022020000')
    def distance(k,col):
        a,b=pal[2*k:2*k+2]
        return sum((255*v-7*c)**2 for v,c in zip((a>>4,b,a&7),col))
    base,mask,accent,shape=map(bytearray,[b'']*4)
    for row in rows(f'zone{zone}/{pattern:02X}.png'):
        (p,a),(q,b)=layers(row)
        k=min(set(inks)-{0,14},key=lambda k:(distance(k,p),k)) if p else 0
        base.append(inks.index(k))
        shape.append(a|b)
        mask.append(b)
        accent.append(min(set(range(1,14))-{k},key=lambda j:(distance(j,q),j)) if q else 0)
    return base,mask,accent,shape
if __name__=='__main__':
    data=bytearray()
    palette=[None]
    index=[]
    for path in sorted(z.namelist()):
        if not path.startswith('two_ink_per_line/'):continue
        name=path.split('/',1)[1]
        index.append(f'{len(data)} {name}')
        planes=[bytearray() for _ in range(4)]
        for row in rows(name):
            for i,(p,bits) in enumerate(layers(row)):
                if p not in palette:palette.append(p)
                planes[2*i].append(bits)
                planes[2*i+1].append(palette.index(p))
            assert [next((palette[planes[i+1][-1]] for i in [0,2] if planes[i][-1]&(128>>x)),None) for x in range(8)]==row
        for i in (0,2): data.extend(planes[i]+bytes(16)+planes[i+1])
    assert len(palette)<=16
    pal=bytearray(32)
    for i,p in enumerate(palette[1:],1):
        r,g,b=[round(v*7/255) for v in p]
        pal[2*i:2*i+2]=bytes([16*r+b,g])
    Path('study.pal').write_bytes(pal)
    Path('study.bin').write_bytes(data)
    Path('study.txt').write_text('\n'.join(index))
    print(len(index),len(palette))
