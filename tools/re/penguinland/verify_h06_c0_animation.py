#!/usr/bin/env python3
"""ROM-verified C0 macrocell animation transitions. Never exports ROM content."""
import argparse
import hashlib
from pathlib import Path
p=argparse.ArgumentParser()
p.add_argument("rom", type=Path)
r=p.parse_args()
rom=r.rom.read_bytes()
assert len(rom)==131072
assert hashlib.sha256(rom).hexdigest()=="4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310"
signatures={
 0x1547:"cd 44 07 e6 f0 fe c0 20 0e 3e 01 32 a2 c2 7d e6 bc 6f 22 a3 c2",
 0x3528:"3a a2 c2 b7 c8 cd 3b 35 af 32 a2 c2 21 00 00 22 a3 c2 c9",
 0x353b:"ed 5b a3 c2 7a f6 40 57 06 05 21 86 c1",
 0x356c:"3e 86 77 d5 ed 5b a3 c2 7a f6 40 57 23 36 01 23 73 23 72 d1 c9",
 0x3581:"21 86 c1 06 05 11 04 00 7e 07 dc 92 35 19 10 f8 c9",
 0x359c:"23 35 c0 36 10 2b 35 7e e6 0f 28 19 23 23 5e 23 56 21 30 0a fe 01 cc b7 23 87 4f 06 00 09 7e 23 66 6f c3 8d 23",
 0x23b7:"ed 5f e6 0f 4f 3a 83 c1 b9 c2 ca 23 3c e6 0f 4f 32 83 c1 79 21 a7 24 c9",
 0x238d:"d5 cd 98 23 d1 01 40 00 eb 09 eb",
 0x2398:"7b d3 bf 7a d3 bf f5 f1 7e d3 be f5 f1 23 7e d3 be f5 f1 23 7e d3 be f5 f1 23 7e d3 be 23 c9",
}
for a, signature in signatures.items():
 s=bytes.fromhex(signature)
 assert rom[a:a+len(s)]==s,hex(a)
print("PASS: source ROM SHA and",len(signatures),"exact opcode signatures")
for phase,expected in ((5,0x60),(4,0x60),(3,0x60),(2,0)):
 ptr=int.from_bytes(rom[0x0A30+2*phase:0x0A32+2*phase],"little")
 words=[int.from_bytes(rom[ptr+i:ptr+i+2],"little") for i in (0,2,4,6)]
 assert all((word>>8)&0xf0==expected for word in words)
 print("phase",phase,"class",f"{expected:02X}","table",f"{ptr:04X}")
variants={}
for index in range(16):
 ptr=int.from_bytes(rom[0x24A7+2*index:0x24A9+2*index],"little")
 words=[int.from_bytes(rom[ptr+i:ptr+i+2],"little") for i in (0,2,4,6)]
 assert all((word>>8)&0xf0==0 for word in words)
 variants[ptr]=variants.get(ptr,0)+1
assert sorted(variants.values())==[1,1,2,12]
print("PASS: final random variants preserve class 00")
tag,timer=0x86,1
ticks=[]
for n in range(1,82):
 if not tag&0x80: break
 timer-=1
 if timer==0:
  timer=16
  tag-=1
  ticks.append((n,tag))
assert ticks==[(1,0x85),(17,0x84),(33,0x83),(49,0x82),(65,0x81),(81,0x80)]
print("PASS: service ticks",ticks)
for y in range(0,32,2):
 for x in range(0,32,2):
  a=0x3800+64*y+2*x
  assert (a&0xff00)|((a&0xff)&0xbc)==a
  assert [a,a+2,a+64,a+66]==[0x3800+64*(y+dy)+2*(x+dx) for dy,dx in ((0,0),(0,1),(1,0),(1,1))]
print("PASS: 256 macroblock destinations")
