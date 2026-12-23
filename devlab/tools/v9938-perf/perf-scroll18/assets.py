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
(p/'patterns.bin').write_bytes(mask+player+target)
(p/'colors.bin').write_bytes(bytes([0x81])*224+bytes([1])*224+bytes([7])*16+bytes([10])*16+bytes(32))
# SAT: 14 mask sprites per side, two actors, terminator.
sat=bytes(v for side in range(2) for line in range(14) for v in ((16*line-1)&255,24 if side==0 else 248,0,0))
sat+=bytes([103,112,4,0,103,160,8,0,216,0,0,0,0,0,0,0])
assert len(sat)==128
(p/'sat.bin').write_bytes(sat)
