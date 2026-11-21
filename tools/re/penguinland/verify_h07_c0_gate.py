#!/usr/bin/env python3
"""ROM-hash-gated C0 event predicate proof. No proprietary assets emitted."""
import argparse
import hashlib
from pathlib import Path
p=argparse.ArgumentParser()
p.add_argument("rom",type=Path)
rom=p.parse_args().rom.read_bytes()
assert len(rom)==131072
assert hashlib.sha256(rom).hexdigest()=="4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310"
sig=bytes.fromhex("fd 46 08 fd 4e 06 c5 cd a6 07 e6 e0 c1 ca ee 15 3a 81 c2 57 3a 82 c2 aa 20 08 7a e6 f0 fe 90 ca ee 15 cd 44 07 e6 f0 fe c0 20 0e 3e 01 32 a2 c2 7d e6 bc 6f 22 a3 c2")
assert rom[0x1525:0x1525+len(sig)]==sig
def c0_gate(left,right,center):
    if ((left|right)&0xE0)==0:return False
    if left==right and (left&0xF0)==0x90:return False
    return (center&0xF0)==0xC0
cases=[(0,0,0xC0,False),(0,0x20,0xC0,True),(0x20,0x20,0xC0,True),(0x90,0x90,0xC0,False),(0x90,0x20,0xC0,True),(0x20,0x20,0x60,False),(0xE0,0,0xC0,True)]
for left,right,center,expected in cases:
    assert c0_gate(left,right,center)==expected,(left,right,center)
print("PASS: original-ROM identity, exact event gate bytes and 7 synthetic vectors")
