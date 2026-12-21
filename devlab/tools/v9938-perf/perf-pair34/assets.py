"""Original looping panoramic background, opaque masks and geometric sprite assets."""
from PIL import Image,ImageDraw
from pathlib import Path
p=Path(__file__).parent
im=Image.new('P',(256,212),2);d=ImageDraw.Draw(im)
# Periodic scene with nonuniform columns and rows (seams uniquely identifiable).
for x in range(256):
    h=28+((x*13//9)^(x//17)*7)%45
    d.line((x,0,x,211),fill=2+(x//32)%3)
    d.line((x,78-h//2,x,111),fill=5+(x//16)%4)
    d.line((x,148,x,211),fill=3+(x//8)%4)
for x in range(0,256,16):
    d.rectangle((x,145,x+5,150),fill=12)
    d.rectangle((x+3,163,x+12,169),fill=9+(x//16)%4)
    d.line((x,196,x+7,200),fill=15)
for y in range(12,75,11):
    for x in range((y*7)%23,256,23):d.point((x,y),fill=14)
for x in (4,68,132,196):
    d.rectangle((x,115,x+10,143),fill=10)
    d.rectangle((x+2,116,x+8,124),fill=15)
# No external art. 16x16 sprite patterns, left 16 bytes then right 16 bytes.
def pattern(shape):
    a=Image.new('1',(16,16));shape(ImageDraw.Draw(a))
    return bytes(sum((int(bool(a.getpixel((x,y))))<<(7-(x%8))) for x in range(k,k+8)) for k in (0,8) for y in range(16))
mask=bytes([255])*32
player=pattern(lambda d:(d.polygon([(7,0),(15,12),(8,15),(0,12)],fill=1),d.rectangle((6,7,9,10),fill=0)))
target=pattern(lambda d:(d.polygon([(7,0),(15,7),(7,15),(0,7)],fill=1),d.polygon([(7,4),(11,7),(7,11),(4,7)],fill=0)))
packed=im.tobytes();(p/'world.bin').write_bytes(bytes((packed[i]<<4)|packed[i+1] for i in range(0,len(packed),2)))
# 128 mapped strips = 2048 pixels. Non-repeating deterministic sequence.
# Full world is not stored in VRAM, only 16 reusable source strips.
import random
rng=random.Random(190027)
mapping=bytes(rng.randrange(16) for _ in range(128))
assert any(mapping[i]!=mapping[i%16] for i in range(16,128))
(p/'map.bin').write_bytes(mapping)
drone=pattern(lambda d:(d.ellipse((1,2,14,13),fill=1),d.rectangle((5,5,10,10),fill=0)))
(p/'patterns.bin').write_bytes(mask+player+target+drone)
(p/'colors.bin').write_bytes(bytes([0x81])*128+bytes([1])*128+bytes([7])*16+bytes([10])*16+bytes([0x8a])*16+b''.join(bytes([c])*16 for c in [8,9,12,13,14,11,6,5])+bytes(80))
assert (p/'colors.bin').stat().st_size==512
def table(first):
    sat=bytes(v for side in range(2) for line in range(8) for v in ((first+16*line-1)&255,24 if side==0 else 248,0,0))
    sat+=bytes([103,112,4,0,220,0,8,0,220,0,8,0])
    sat+=bytes(v for i in range(8) for v in (220,48,12,0))
    sat+=bytes([216,0,0,0])+bytes(16)
    assert len(sat)==128
    return sat
(p/'sat.bin').write_bytes(table(0)+table(96))
actor=Image.new('P',(48,16),0);b=ImageDraw.Draw(actor)
b.polygon([(7,0),(15,5),(12,14),(6,15),(1,11),(0,4)],fill=9)
b.ellipse((4,3,11,10),fill=14);b.point((8,5),fill=15)
b.rectangle((5,11,10,12),fill=6)
b.polygon([(23,0),(31,5),(29,14),(19,15),(16,7)],fill=12)
b.line((20,4,27,10),fill=6,width=3);b.point((24,4),fill=15)
b.polygon([(39,0),(47,7),(39,15),(32,7)],fill=11)
b.ellipse((35,4,43,12),fill=7);b.rectangle((38,6,40,9),fill=0)
v=actor.tobytes()
(p/'bitmap.bin').write_bytes(bytes((v[i]<<4)|v[i+1] for i in range(0,len(v),2)))

# Lossless byte RLE, count 1..255 plus value, zero terminator.
raw=(p/'world.bin').read_bytes(); packed=bytearray(); i=0
while i<len(raw):
    j=i+1
    while j<len(raw) and raw[j]==raw[i] and j-i<255:j+=1
    packed.extend((j-i,raw[i]));i=j
packed.append(0);(p/'world.rle').write_bytes(packed)
assert b''.join(bytes([packed[k+1]])*packed[k] for k in range(0,len(packed)-1,2))==raw

# Immutable pair art at X48 and X64, both identity orders in Y,
# always composite in identity draw order (actor 1 over actor 0).
pairs=Image.new('P',(32,20),0)
for k,offsets in enumerate(((0,4),(4,0))):
    for i,dy in enumerate(offsets):
        for y in range(16):
            for x in range(16):
                c=actor.getpixel((16*i+x,y))
                if c:pairs.putpixel((16*k+x,y+dy),c)
v=pairs.tobytes()
(p/'pair.bin').write_bytes(bytes((v[i]<<4)|v[i+1] for i in range(0,len(v),2)))
