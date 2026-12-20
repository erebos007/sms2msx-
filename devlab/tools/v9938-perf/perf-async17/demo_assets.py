"""Original geometric game/lab assets, indexed SCREEN5, no existing game assets."""
from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
p=Path(__file__).parent
bg=Image.new('P',(256,212),1);d=ImageDraw.Draw(bg)
# Palette supplied by ROM, using screen5 indices.
d.rectangle((0,0,255,23),fill=4)
d.line((0,23,255,23),fill=6,width=2)
d.rectangle((4,28,251,207),outline=6,width=1)
for y in range(32,208,16):
    for x in range(8,248,16):
        d.point((x,y),fill=5);d.point((x+1,y),fill=5)
font=ImageFont.load_default()
d.text((8,5),'PIXEL COURIER',font=font,fill=15)
d.text((121,5),'ARROWS',font=font,fill=14)
d.text((184,5),'SCORE',font=font,fill=15)
# Original abstract player and target, transparent zero.
atlas=Image.new('P',(256,16),0);a=ImageDraw.Draw(atlas)
a.polygon([(7,0),(13,5),(15,12),(8,15),(0,12),(2,5)],fill=7)
a.polygon([(7,2),(11,6),(12,11),(7,13),(3,11),(4,6)],fill=8)
a.rectangle((5,5,9,7),fill=15)
a.point((7,11),fill=14)
a.polygon([(23,0),(31,7),(23,15),(16,7)],fill=10)
a.polygon([(23,3),(28,7),(23,12),(19,7)],fill=11)
a.point((23,7),fill=15)
# 8x12 digit tiles, opaque background same as HUD.
for i in range(10):
    x=32+8*i
    a.rectangle((x,0,x+7,11),fill=4)
    a.text((x+1,-1),str(i),font=font,fill=15)
# Three original moving geometric drones for the workload switch.
for x,col in [(112,13),(128,12),(144,9)]:
    a.ellipse((x+1,1,x+14,14),fill=col)
    a.rectangle((x+5,4,x+10,11),fill=15)
    a.point((x+7,7),fill=1)
def pack(img):
    data=img.tobytes()
    return bytes((data[i]<<4)|data[i+1] for i in range(0,len(data),2))
(p/'background.bin').write_bytes(pack(bg));(p/'atlas.bin').write_bytes(pack(atlas))
