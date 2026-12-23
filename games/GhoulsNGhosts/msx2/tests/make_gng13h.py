"""Rebuild only private sprite records and plant tiles in verified GNG13G.
Requires matching source tree, owner crop/converter, original SMS and baseline.
Usage: make_gng13h.py SMS CROP_ZIP CONVERTER BASE_ROM OUTPUT_ROM
"""
from pathlib import Path
from collections import Counter
import hashlib, struct, sys
from arthur_rgb import ArthurRGB, sms_pixels
from audit_arthur_rgb import stored, unpack
from wide import actor_bounds, plant_tiles, patterns

def main(sms, archive, converter, base, out):
    rom = sms.read_bytes(); old = base.read_bytes(); new = bytearray(old)
    assert hashlib.sha256(rom).hexdigest() == '19b2d692a9a57aac3ab465a352c5e7d7f4b0f08a7ffaa27cc716c644876c58fb'
    assert hashlib.sha256(old).hexdigest() == 'd97ed28d6a307391b08e69b10faa08cefaa4d846a8cf0fe8cfb84fe24fa007f8'
    a = ArthurRGB(rom,archive,converter); counts=Counter(); groups=Counter()
    for key in range(256):
        pose=key&127; flash=82<=pose<=104
        if flash: pose=pose-82 if pose<104 else 81
        if pose not in a.mapping: continue
        first,px=sms_pixels(rom,pose,key&128)
        src={(x-first[0],y-first[1]):v for (x,y),v in px.items()}
        before=stored(old,key); after=a.record(pose,key&128,flash=flash)
        assert len(after)==len(before) and after[0:2]==before[0:2]
        b,p0=unpack(before); c,p1=unpack(after)
        assert b.keys()==c.keys()==src.keys() and p1<=6 and p1<=p0
        for k,v in src.items():
            rgb=(255,255,255) if flash and v in (6,7) else a.desired[pose][v]
            neutral=max(rgb)==min(rgb)
            if v==1: assert c[k]==12
            for label,pix in [('before',b),('after',c)]:
                got=a.palettes[0][pix[k]]; wrong=((v==1)!=(pix[k]==12)) or (neutral!=(max(got)==min(got)))
                counts[label+'_family_errors']+=wrong
                if not flash and 22<=pose<64:
                    groups[label+'_skin_grey']+=not neutral and max(got)==min(got)
                    groups[label+'_fabric_warm']+=neutral and v!=1 and max(got)!=min(got)
        bank,addr=struct.unpack_from('<BH',old,0x80800+4*key); off=bank*8192+addr-0xa000
        assert old[off:off+len(before)]==before
        new[off:off+len(after)]=after
        counts.update(records=1,pixels=len(src),changed=before!=after,slots=after[1])
    assert counts['records']==198 and counts['pixels']==67114
    assert counts['after_family_errors']==14 and groups['after_skin_grey']==0
    # Recompute the conservative admission table; the slot budget is not increased.
    off=33*16384+0x3100
    assert old[off:off+1024]==actor_bounds(old)
    bounds=actor_bounds(new); print('actor bounds changed bytes',sum(x!=y for x,y in zip(old[off:off+1024],bounds)))
    new[off:off+1024]=bounds
    # Independent name-table bit-8 calculation vs build generator.
    raw=patterns(rom,0); lut=(0,1,0,2,1,5,6,7,8,9,10,11,12,0,14,15); want=bytearray()
    for name in range(0x93,0xaa):
        k=name | (1<<8)
        for y in range(8):
            row=raw[k*32+y*4:k*32+y*4+4]
            pix=[lut[sum(bool(p&(128>>x))<<n for n,p in enumerate(row))] for x in range(8)]
            want.extend(a*16+b for a,b in zip(pix[::2],pix[1::2]))
    assert bytes(want)==plant_tiles(rom) and len(want)==736
    off=33*16384+0x3700
    print('plant bytes changed',sum(x!=y for x,y in zip(old[off:off+736],want)))
    new[off:off+736]=want
    print(dict(counts),dict(groups)); print('SHA256',hashlib.sha256(new).hexdigest())
    out.write_bytes(new)
if __name__=='__main__':main(*map(Path,sys.argv[1:]))
