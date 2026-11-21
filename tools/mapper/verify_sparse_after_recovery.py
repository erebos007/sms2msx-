#!/usr/bin/env python3
"""Independent whole-ring audit at distributed-edit recovery completion."""
import argparse
import hashlib
from pathlib import Path
p=argparse.ArgumentParser()
p.add_argument('--assets',type=Path,required=True)
p.add_argument('--capture-dir',type=Path,required=True)
a=p.parse_args()
m=(a.capture_dir/'after_recovery_meta.bin').read_bytes()
pnt=(a.capture_dir/'after_recovery_pnt.bin').read_bytes()
assert len(m)==4 and m[0]==0x6d and m[3]==3,(len(m),m.hex())
assert len(pnt)==1024,len(pnt)
scroll=m[2]
assert 0<=scroll<=86,scroll
world=bytearray((a.assets/'screen4_g3_pnt_world.bin').read_bytes())
assert len(world)==3520
world[10*32+4]=0x52
world[77*32+9]=0x53
world[30*32+5]=0x54
for x in range(17):
    world[(45+x%3)*32+x//3]=0x60+x
expected=bytearray(1024)
for y in range(scroll,scroll+32):
    expected[(y&31)*32:((y&31)+1)*32]=(world[y*32:(y+1)*32] if y<110 else bytes(32))
assert pnt==expected,('ring mismatch',[(i,a,b) for i,(a,b) in enumerate(zip(pnt,expected)) if a!=b][:10])
for y in (45,46,47):
    assert scroll<=y<scroll+32,(scroll,y)
    assert pnt[(y&31)*32:((y&31)+1)*32]==world[y*32:(y+1)*32],y
print('PASS intermediate whole-ring VRAM: 1024/1024 bytes, edited rows 45,46,47 exact')
print('camera tile row',scroll,'recovery rows completed',m[3])
print('SHA256',hashlib.sha256(pnt).hexdigest())
