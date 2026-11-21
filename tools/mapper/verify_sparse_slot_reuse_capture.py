#!/usr/bin/env python3
"""Capture PNT after the torn slot-31 abort/recovery, before ROW63 streaming."""
import argparse
import hashlib
from pathlib import Path
p=argparse.ArgumentParser()
p.add_argument('--assets',type=Path,required=True)
p.add_argument('--capture-dir',type=Path,required=True)
a=p.parse_args()
meta=(a.capture_dir/'slot_reuse_meta.bin').read_bytes()
ring=(a.capture_dir/'slot_reuse_pnt.bin').read_bytes()
assert len(meta)==4 and meta[0]==0x6e,(len(meta),meta.hex())
assert len(ring)==1024,len(ring)
scroll=meta[2]
assert scroll==31,('expected ring turnover top31',scroll,meta.hex())
assert meta[3]==2,('two recovered slots',meta.hex())
world=bytearray((a.assets/'screen4_g3_pnt_world.bin').read_bytes())
assert len(world)==3520
world[31*32+3]=0x91
world[63*32+4]=0x92  # nonresident: not in the current physical ring
world[36*32+7]=0x93
expected=bytearray(1024)
for y in range(scroll,scroll+32):
    expected[(y&31)*32:((y&31)+1)*32]=world[y*32:(y+1)*32]
diff=[(i,got,want) for i,(got,want) in enumerate(zip(ring,expected)) if got!=want]
assert not diff,('physical ring mismatches',diff[:12])
assert ring[(31&31)*32+3]==0x91
assert ring[(36&31)*32+7]==0x93
assert ring[(31&31)*32+4]!=0x92, 'incoming row 63 must not replace outgoing row 31 prematurely'
print('PASS slot-reuse physical VRAM: 1024/1024, top=31, 2 recovered rows')
print('SHA256',hashlib.sha256(ring).hexdigest())
