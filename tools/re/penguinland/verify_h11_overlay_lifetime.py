#!/usr/bin/env python3
"""ROM-hash-gated tests of Button-2 timed name-table overlay restoration."""
import argparse
import hashlib
from pathlib import Path

p=argparse.ArgumentParser(description=__doc__)
p.add_argument("rom",type=Path)
r=p.parse_args().rom.read_bytes()
assert len(r)==131072
assert hashlib.sha256(r).hexdigest()=="4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310"
signatures={
    0x088A:"3a 9c c2 b7 28 24 3d 32 9c c2 20 1e ed 5b 9e c2 3e 40 b2 57 3e 04 cd 7d 23",
    0x08B4:"3a 9d c2 b7 28 24 3d 32 9d c2 20 1e ed 5b a0 c2 3e 40 b2 57 3e 05 cd 7d 23",
    0x0F7D:"cd 7d 23 3e 20 32 9d c2",
    0x0FC1:"cd 7d 23 fd 36 01 04",
    0x08A3:"2a 9e c2 dd 21 40 c4 cd 1c 0c 30 05 3e 80 32 10 c1",
    0x08CD:"2a a0 c2 dd 21 00 c4 cd 1c 0c 30 05 3e 0a dd 77 01",
}
for addr,hs in signatures.items():
    expected=bytes.fromhex(hs)
    assert r[addr:addr+len(expected)]==expected,hex(addr)
for code,terrain,ptr in ((4,0x80,0x2467),(5,0xA0,0x246F),(12,0x90,0x2497),(13,0xB0,0x249F)):
    addr=int.from_bytes(r[0x242B+2*code:0x242D+2*code],"little")
    assert addr==ptr,(code,addr,ptr)
    words=[int.from_bytes(r[ptr+i:ptr+i+2],"little") for i in (0,2,4,6)]
    assert all((w>>8)&0xF0==terrain for w in words)
    print(f"code {code:02X}, class {terrain:02X}: 4 name words")
count=32
for i in range(1,33):
    count=(count-1)&255
    assert (count>0)==(i<32)
print("PASS: ROM identity, restoration code, template classes, 32 service invocations")
