"""Format à masques et XOR par unités de 32 octets. Les masques et les bits inutilisés restent ceux de la référence."""
from pathlib import Path
import struct,sys,json
from PIL import Image

def parse(r,o):
    magic,n,d=struct.unpack_from('<HHH',r,o)
    end=o+d+(n+3)//4
    if magic!=1 or not 1<=n<=512 or d<6 or end>(o//16384+1)*16384:return
    pos=o+6
    items=[]
    for i in range(n):
        mode=(r[o+d+i//4]>>(2*(i%4)))&3
        mask=[0,0xffffffff,None,None][mode]
        if mode>=2:
            if pos+4>o+d:return
            mask=int.from_bytes(r[pos:pos+4],'little')
            pos+=4
        items.append((mode,mask,pos))
        pos+=mask.bit_count()
        if pos>o+d:return
    if pos==o+d:return end,items

def discover(r):
    for o in range(len(r)-6):
        if r[o:o+2]==b'\1\0':
            result=parse(r,o)
            if result:yield o,*result

def decode(r,items):
    out=bytearray()
    for mode,mask,p in items:
        tile=bytearray(32)
        for j in range(32):
            if mask>>j&1:
                tile[j]=r[p]
                p+=1
            if mode==3 and j%16>=2:tile[j]^=tile[j-2]
        out.extend(tile)
    return out

def encode(out,items,raw):
    if len(raw)!=len(items)*32:raise ValueError('Nombre de tuiles')
    for i,(mode,mask,p) in enumerate(items):
        for j in range(32):
            k=i*32+j
            val=raw[k]^(raw[k-2] if mode==3 and j%16>=2 else 0)
            if mask>>j&1:
                out[p]=val
                p+=1
            elif val:raise ValueError(f'Tuile {i}, octet {j} incompatible avec le masque de référence')

def atlas(data):
    im=Image.new('P',(128,8*((len(data)//32+15)//16)))
    im.putpalette([v*17 for v in range(16) for _ in range(3)])
    pixels=im.load()
    for i in range(len(data)//32):
        for y in range(8):
            row=data[i*32+y*4:i*32+y*4+4]
            for x in range(8):
                pixels[i%16*8+x,i//16*8+y]=sum(((v>>(7-x))&1)<<j for j,v in enumerate(row))
    return im

def planar(im,n):
    pixels=im.load()
    if im.mode!='P' or im.size!=(128,8*((n+15)//16)) or im.getextrema()[1]>15:raise ValueError('PNG indexé 4 bits attendu')
    out=bytearray()
    for i in range(n):
        for y in range(8):
            for j in range(4):
                out.append(sum(((pixels[i%16*8+x,i//16*8+y]>>j)&1)<<(7-x) for x in range(8)))
    return out

def run(action,src,folder,target=None):
    r=src.read_bytes()
    blocks=list(discover(r))
    if not blocks:raise ValueError('Aucun bloc')
    if any(a[1]>b[0] for a,b in zip(blocks,blocks[1:])):raise ValueError('Blocs candidats imbriqués, vérifier les bornes')
    if action=='export':folder.mkdir(exist_ok=False)
    elif action!='import' or target is None:raise ValueError('export ROM dossier ou import ROM dossier sortie')
    out=bytearray(r)
    index=[]
    for o,end,items in blocks:
        path=folder/f'{o:05X}.png'
        if action=='export':
            raw=decode(r,items)
            atlas(raw).save(path)
            index.append(dict(offset=o,end=end,tiles=len(items),bank=o//16384,pc=min(2,o//16384)*16384+o%16384))
        else:
            with Image.open(path) as im:raw=planar(im,len(items))
            out[o:end]=bytes(end-o)
            out[o:o+6]=r[o:o+6]
            ctrl=o+int.from_bytes(r[o+4:o+6],'little')
            out[ctrl:end]=r[ctrl:end]
            for mode,mask,p in items:
                if mode>=2:out[p-4:p]=mask.to_bytes(4,'little')
            encode(out,items,raw)
            if decode(out,items)!=raw:raise ValueError(path)
    if action=='export':(folder/'index.json').write_text(json.dumps(index,indent=2))
    else:
        with target.open('xb') as f:f.write(out)
    print(len(blocks),sum(len(t) for _,_,t in blocks),sum(e-o for o,e,_ in blocks))

if __name__=='__main__':run(sys.argv[1],*map(Path,sys.argv[2:]))
