"""Lower bound for SCREEN4 colour loss on source-referenced wide tiles."""
from collections import Counter
from pathlib import Path
import struct
import sys


def audit(cart, directory, zone):
    # The complete level metatile dictionary may include unused entries.
    raw=(directory/f'{zone:02d}'/'metatiles.bin').read_bytes()
    names=set(struct.unpack('<1024H',raw))
    base=(32+zone)*16384
    inks=cart[0x80600+zone*16:0x80610+zone*16]
    actual=set((name&511,bool(name&0x800)) for name in names)
    changed=rows=over=0
    for tile,alt in actual:
        data=cart[base+tile*32:base+tile*32+32]
        for start in range(0,32,4):
            pix=[v for b in data[start:start+4] for v in (b>>4,b&15)]
            if alt:
                pix=[inks[v] for v in pix]
            c=Counter(pix); rows+=1
            if len(c)>2:
                over+=1;changed+=8-sum(n for _,n in c.most_common(2))
    print(zone,len(actual),over,rows,changed,round(100*changed/(8*rows),2))


if __name__=='__main__':
    cart=Path(sys.argv[1]).read_bytes()
    for zone in range(2,22):audit(cart,Path(sys.argv[2]),zone)
