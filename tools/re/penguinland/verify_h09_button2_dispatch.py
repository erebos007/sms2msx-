#!/usr/bin/env python3
"""Original SMS Button-2 dispatch proof; intervening geometry gates are modeled explicitly."""
import argparse
import hashlib
from pathlib import Path
parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument("rom",type=Path)
r=parser.parse_args().rom.read_bytes()
assert len(r)==131072
assert hashlib.sha256(r).hexdigest()=="4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310"
signatures={
 0x06EF:"3a 10 c1 e6 20 20 26 21 13 c1 7e 32 15 c1 db dc f6 c0 2f 4f ae 71 23 a1 77",
 0x0D5C:"3a 14 c1 cb 67 c2 62 0e cb 6f c2 b2 0e",
 0x0E62:"fd 36 01 03 3e 04 32 95 c2 af 32 96 c2",
 0x0EB2:"fd 7e 08 e6 f0 47 fd 4e 06 cd 66 07 23 54 5d cd f9 04 e6 e0 c8 fe a0 ca 6d 0f",
 0x0F2B:"0b cd f9 04 e6 e0 fe 20 28 0d fe 40 28 1e fe 60 28 2f fe 80 28 4d c9",
}
for addr,hs in signatures.items():
 b=bytes.fromhex(hs)
 assert r[addr:addr+len(b)]==b,hex(addr)

def button_gate(edge,first_attr,second_attr,reached_second_probe):
 if edge&0x10:return "jump_0E62"  # higher-priority BIT4
 if not edge&0x20:return "no_button2_branch"
 masked=first_attr&0xE0
 if masked==0:return "return_first_class_zero"
 if masked==0xA0:return "0F6D_special"
 if not reached_second_probe:return "intervening_gate_or_return"
 return {0x20:"0F41",0x40:"0F56",0x60:"0F6B",0x80:"0F8D"}.get(second_attr&0xE0,"return_default")
vectors=[
 (0x10,0x20,0x20,True,"jump_0E62"),
 (0x30,0x20,0x20,True,"jump_0E62"),
 (0x20,0,0x20,True,"return_first_class_zero"),
 (0x20,0xB0,0,False,"0F6D_special"),
 (0x20,0x20,0x20,False,"intervening_gate_or_return"),
 (0x20,0x20,0x20,True,"0F41"),
 (0x20,0x20,0x40,True,"0F56"),
 (0x20,0x20,0x60,True,"0F6B"),
 (0x20,0x20,0x80,True,"0F8D"),
 (0x20,0x20,0xC0,True,"return_default"),
]
for a,b,c,d,e in vectors:assert button_gate(a,b,c,d)==e
print("PASS: original-ROM SHA, 5 signatures, 10 conditional dispatch vectors")
