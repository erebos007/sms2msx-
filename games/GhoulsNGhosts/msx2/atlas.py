from contextlib import nullcontext
from PIL import Image
from zipfile import ZipFile
from io import BytesIO
import os

def atlas(rom):
    from graphics import decode,parse
    cells={}
    for first,address in [(120,0x2c195),(124,0x2c213),(132,0x2a07d),(172,0x2a4bf)]:
        raw=decode(rom,parse(rom,address)[1])
        for i in range(0,len(raw),64):
            cells[first+i//32]=raw[i:i+64]
    data=bytearray(4096)
    inks=[0,12,1,8,7,13,2,11,3,14,4,2,6,5,2,3]
    with (ZipFile(os.environ['STUDY']) if os.getenv('STUDY') else nullcontext()) as z:
        for i,k in enumerate(range(120,192,2)):
            tile=cells.get(k,bytes(64))
            if z and 182<=k<=188:
                im=Image.open(BytesIO(z.read(f'rgba/zone0/{k:02X}.png'))).convert('RGBA')
            for y in range(16):
                for x in range(8):
                    idx=inks[sum(((p>>(7-x))&1)<<j for j,p in enumerate(tile[y*4:y*4+4]))]
                    if z and 182<=k<=188:
                        r,g,b,a=im.getpixel((x,y))
                        idx=0 if not a else 12 if max(r,g,b)<65 else 1 if r>=245 else 2 if r==g==b else 8 if r>=210 else 7
                    pos=(16*(i//32)+y)*128+(i%32)*4+x//2
                    data[pos]|=idx<<(4 if not x%2 else 0)
    for a,b in [(0x78,0x8e),(0x7a,0x8c),(0x84,0x92),(0x86,0x90),(0x88,0x96),(0x8a,0x94)]:
        for y in range(16):
            row=lambda k:data[y*128+(k-120)*2:y*128+(k-120)*2+4].hex()
            assert row(a)==row(b)[::-1]
    return data[:2048]+b"".join(data[i:i+16] for i in range(2048,4096,128))
