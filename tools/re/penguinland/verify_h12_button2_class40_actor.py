#!/usr/bin/env python3
"""Original SMS class40 Button2 actor state-23/24 delayed terrain-clear verification."""
import argparse
import hashlib
from pathlib import Path
p=argparse.ArgumentParser(description=__doc__)
p.add_argument("rom",type=Path)
r=p.parse_args().rom.read_bytes()
assert len(r)==131072
assert hashlib.sha256(r).hexdigest()=="4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310"
signatures={
    0x0F57:"cd 49 0c c0 dd 71 25 dd 70 26 dd 36 01 23",
    0x196A:"fd 36 01 24 fd 36 03 e4 fd 36 04 1a",
    0x19CC:"fd 36 27 40 3e 0c fd 77 2e",
    0x19DB:"fd 35 27 28 1d",
    0x1A09:"fd 36 01 25 fd 5e 25 fd 7e 26 f6 40 57 3e 00 cd 7d 23",
}
for addr,hs in signatures.items():
    expected=bytes.fromhex(hs)
    assert r[addr:addr+len(expected)]==expected,hex(addr)
for state,target in ((0x23,0x196A),(0x24,0x19DB),(0x25,0x1A1F)):
    i=0x1B5C+state*2
    assert int.from_bytes(r[i:i+2],"little")==target
assert 0x19E0+0x1D==0x19FD
ptr=int.from_bytes(r[0x242B:0x242D],"little")
assert ptr==0x2447
words=[int.from_bytes(r[ptr+i:ptr+i+2],"little") for i in (0,2,4,6)]
assert words==[0x0100]*4
n=0x40
for i in range(1,65):
    n-=1
    assert (n==0)==(i==64)
print("PASS: source ROM hash, 5 opcode signatures, 23->24->25 state map, 64 ticks, class 00 block")
