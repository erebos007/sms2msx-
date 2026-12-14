from contextlib import nullcontext
from PIL import Image
from zipfile import ZipFile
from io import BytesIO
import os

def atlas(rom,zone=None):
    from graphics import decode,parse
    cells={}
    sources=[(120,0x2c195),(124,0x2c213),(132,0x2a07d),(172,0x2a4bf)]
    if zone==1:
        sources=[(120,0x2ab2e),(124,0x2c213),(132,0x2ab96),(172,0x2aefc)]
    for first,address in sources:
        raw=decode(rom,parse(rom,address)[1])
        for i in range(0,len(raw),64):
            cells[first+i//32]=raw[i:i+64]
    data=bytearray(4096)
    inks=[0,12,1,8,7,13,2,11,3,14,4,2,6,5,2,3]
    with (ZipFile(os.environ['STUDY']) if os.getenv('STUDY') else nullcontext()) as z:
        for i,k in enumerate(range(120,192 if zone is None else 248,2)):
            tile=cells.get(k,bytes(64))
            if not zone and z and 182<=k<=188:
                im=Image.open(BytesIO(z.read(f'rgba/zone0/{k:02X}.png'))).convert('RGBA')
            for y in range(16):
                for x in range(8):
                    idx=inks[sum(((p>>(7-x))&1)<<j for j,p in enumerate(tile[y*4:y*4+4]))]
                    if not zone and z and 182<=k<=188:
                        r,g,b,a=im.getpixel((x,y))
                        idx=0 if not a else 12 if max(r,g,b)<65 else 1 if r>=245 else 2 if r==g==b else 8 if r>=210 else 7
                    pos=(16*(i//32)+y)*128+(i%32)*4+x//2
                    data[pos]|=idx<<(4 if not x%2 else 0)
    if zone is not None: return bytes(data)
    for a,b in [(0x78,0x8e),(0x7a,0x8c),(0x84,0x92),(0x86,0x90),(0x88,0x96),(0x8a,0x94)]:
        for y in range(16):
            row=lambda k:data[y*128+(k-120)*2:y*128+(k-120)*2+4].hex()
            assert row(a)==row(b)[::-1]
    return data[:2048]+b"".join(data[i:i+16] for i in range(2048,4096,128))

def hud(rom):
    from graphics import decode,parse
    # F plus 5 charge states and 2 health states, one row in the hidden atlas.
    glyph=bytes.fromhex("007e7e7e60607c7c7c60606060606000")
    out=bytearray(512)
    data=b''.join(decode(rom,parse(rom,a)[1]) for a in (0x2b78a,0x2b73b))
    for j in range(8):
        for y in range(16):
            p=((j-1)*16+y)*4
            for x in range(8):
                idx=sum(((v>>(7-x))&1)<<i for i,v in enumerate(data[p:p+4]))
                ink=[0,12,1,8,7,13,11][idx] if j else (11 if glyph[y]&(128>>x) else 0)
                out[y*32+4*j+x//2]|=ink<<(4 if not x%2 else 0)
    return bytes(out)
