#!/usr/bin/env python3
"""ROM-hash-gated original SMS Button-2 branch and tile-write verification."""
import argparse
import hashlib
from pathlib import Path

parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument("rom",type=Path)
rom=parser.parse_args().rom.read_bytes()
assert len(rom)==131072
assert hashlib.sha256(rom).hexdigest()=="4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310"
expected={0x0F33:(0x20,0x0F42),0x0F37:(0x40,0x0F57),0x0F3B:(0x60,0x0F6C),0x0F3F:(0x80,0x0F8E)}
for pc,(terrain,target) in expected.items():
    assert rom[pc-2:pc]==bytes([0xFE,terrain])
    assert rom[pc]==0x28
    displacement=rom[pc+1]
    if displacement>=128: displacement-=256
    assert pc+2+displacement==target
    print(f"class {terrain:02X} -> {target:04X}")
assert rom[0x0F6C]==0xC9
assert rom[0x0EC7:0x0ECC]==bytes.fromhex("FE A0 CA 6D 0F")
for code,ptr,terrain in ((12,0x2497,0x90),(13,0x249F,0xB0)):
    a=0x242B+2*code
    assert int.from_bytes(rom[a:a+2],"little")==ptr
    words=[int.from_bytes(rom[ptr+k:ptr+k+2],"little") for k in (0,2,4,6)]
    assert all((w>>8)&0xF0==terrain for w in words)
    print(f"descriptor {code:02X} -> class {terrain:02X}")
assert rom[0x0F76:0x0F80]==bytes.fromhex("3E 40 B4 57 5D 3E 0D CD 7D 23")
assert rom[0x0FBA:0x0FC4]==bytes.fromhex("3E 40 B0 57 59 3E 0C CD 7D 23")
assert rom[0x0F42:0x0F57]==bytes.fromhex("3A 92 C2 B7 C0 3E 01 32 92 C2 ED 43 90 C2 3E 87 32 03 DD 18 6D")
assert rom[0x0F57:0x0F6D]==bytes.fromhex("CD 49 0C C0 DD 71 25 DD 70 26 DD 36 01 23 3E 89 32 03 DD 18 58 C9")
assert rom[0x0FC4:0x0FC8]==bytes.fromhex("FD 36 01 04")
print("PASS: ROM SHA, JR targets, branch handlers, two template mutations")
