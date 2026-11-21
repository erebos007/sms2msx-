#!/usr/bin/env python3
"""ROM-verified Button2 0EB2..0F2A geometric predicate; synthetic branch coverage.

Optional H22 breakpoint JSON confirms an original natural Button2 class20 CPU
contact; it does not measure C15B or (IY+21) at entry.
"""
import argparse
import hashlib
import json
from pathlib import Path

SHA='4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310'
SIGNATURES={
 0x0EB2:'fd 7e 08 e6 f0 47 fd 4e 06 cd 66 07 23 54 5d cd f9 04 e6 e0 c8 fe a0 ca 6d 0f',
 0x0ECC:'11 fc ff fd 7e 21 b7 28 03 11 04 00 d5 eb 19 7b ad e6 40 d1 28 0b 7a 11 c0 ff 07 30 03 11 40 00 19',
 0x0EED:'7d e6 3f fe 04 d8 fe 3c d0 44 4d 54 5d cd f9 04 e6 e0 c8',
 0x0F00:'11 c0 ff 19 7c fe 38 30 03 c6 07 67 e5 c5 cd ff 07 79 c1 e1 fe c8 30 11 54 5d cd f9 04 e6 e0 28 08 fe e0 c0 3a 9c c1 b7 c8',
 0x0F29:'50 59 0b cd f9 04 e6 e0 fe 20 28 0d fe 40 28 1e fe 60 28 2f fe 80 28 4d c9',
 0x04F9:'7b d3 bf 7a d3 bf f5 f1 db be c9',
 0x0766:'21 00 38 3a 5b c1 81 38 04 fe e0 38 02 c6 20 16 00 e6 f8 87 cb 12 87 cb 12 87 cb 12 5f 19 78 e6 f8 0f 0f 5f 16 00 19 c9',
 0x07FF:'e5 af 11 00 38 ed 52 e5 7d e6 3e 87 87 47 e1 3a 5b c1 e6 f0 4f 7d cb 1c 1f cb 1c 1f cb 1c 1f e6 f8 91 30 02 c6 e0 4f e1 c9'
}
def name_addr(x,y,scroll):
 t=y+scroll
 cy=t&255
 if t>255 or cy>=0xE0:cy=(cy+0x20)&255
 return (0x3800+((cy&0xF8)<<3)+((x&0xF8)>>2))&65535

def screen_y(addr,scroll):
 delta=(addr-0x3800)&65535
 sy=((delta>>3)&0xF8)-(scroll&0xF0)
 if sy<0:sy=(sy+0xE0)&255
 return sy&255

def gate(x,y,direction,scroll,first,neighbor,upper,c19c):
 first_attr=(name_addr(x&0xF0,y,scroll)+1)&65535
 if (first&0xE0)==0:return ('RET_first_empty',first_attr,None)
 if (first&0xE0)==0xA0:return ('JP_0F6D',first_attr,None)
 delta=4 if direction else -4
 probe=(first_attr+delta)&65535
 if (first_attr^probe)&0x40:
  probe=(probe+(0x40 if delta<0 else -0x40))&65535
 off=probe&0x3F
 if off<4:return ('RET_edge_first2',first_attr,probe)
 if off>=0x3C:return ('RET_edge_last2',first_attr,probe)
 cl=neighbor&0xE0
 if cl==0:return ('RET_neighbor_empty',first_attr,probe)
 overhead=(probe-0x40)&65535
 if overhead>>8<0x38:overhead=(overhead+0x700)&65535
 if screen_y(overhead,scroll)<0xC8:
  top=upper&0xE0
  if top and not(top==0xE0 and c19c!=0):
   return ('RET_upper_blocked',first_attr,probe)
 return ({0x20:'DISPATCH_20',0x40:'DISPATCH_40',0x60:'DISPATCH_60_RET',0x80:'DISPATCH_80'}.get(cl,'RET_other'),first_attr,probe)

def main():
 p=argparse.ArgumentParser(description=__doc__)
 p.add_argument('rom',type=Path)
 p.add_argument('--natural-breakpoint-json',type=Path)
 a=p.parse_args()
 rom=a.rom.read_bytes()
 assert len(rom)==131072 and hashlib.sha256(rom).hexdigest()==SHA
 for pc,h in SIGNATURES.items():
  expected=bytes.fromhex(h)
  assert rom[pc:pc+len(expected)]==expected,hex(pc)
 assert name_addr(0x70,0x50,0)==0x3A9C
 assert gate(0x7A,0x50,0,0,0x20,0x20,0,4)==('DISPATCH_20',0x3A9D,0x3A99)
 samples=[
  (0x7A,0,0x00,0x20,0,4,'RET_first_empty'),
  (0x7A,0,0xA0,0x00,0x20,0,'JP_0F6D'),
  (0x7A,0,0xB0,0x00,0x20,0,'JP_0F6D'),
  (0x7A,0,0x20,0x00,0,4,'RET_neighbor_empty'),
  (0x7A,0,0x20,0x20,0x20,4,'RET_upper_blocked'),
  (0x7A,0,0x20,0x20,0xE0,0,'RET_upper_blocked'),
  (0x7A,0,0x20,0x20,0xE0,1,'DISPATCH_20'),
  (0x7A,0,0x20,0x40,0,4,'DISPATCH_40'),
  (0x7A,0,0x20,0x60,0,4,'DISPATCH_60_RET'),
  (0x7A,0,0x20,0x80,0,4,'DISPATCH_80'),
  (0x7A,0,0x20,0xA0,0,4,'RET_other'),
  (0x7A,0,0x20,0xE0,0,4,'RET_other'),
  (0x7A,1,0x20,0x20,0,4,'DISPATCH_20'),
  (0x00,0,0x20,0x20,0,4,'RET_edge_last2'),
  (0xF0,1,0x20,0x20,0,4,'RET_edge_first2'),
 ]
 for x,side,f,n,u,mode,expected in samples:
  got,_,_=gate(x,0x50,side,0,f,n,u,mode)
  assert got==expected,(x,side,got,expected)
 if a.natural_breakpoint_json:
  d=json.loads(a.natural_breakpoint_json.read_text())
  cpu=d['cpu']
  assert d['rom_sha256']==SHA and d['frame']==2808
  assert(cpu['PC'],cpu['A'],cpu['BC'],cpu['DE'],cpu['IY'])==('0F42','20','3A98','3A99','C400')
  assert d['ram']['ram']['C114']==32
 print('PASS: 8 original ROM opcode spans, 15 synthetic gate vectors, optional natural H22 breakpoint')

if __name__=='__main__':main()
