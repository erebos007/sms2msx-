#!/usr/bin/env python3
"""ROM-hash gated actor-specific classification of 90h/B0h.
Only byte-level source checks and synthetic class vectors; no SMS execution.
"""
import argparse
import hashlib
from pathlib import Path

ROM_SHA='4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310'
LEVEL01_SHA='7b0a0e0323f1ff81e612e87e988dceb85b3bb96c93473377ebfdb6d22659b99f'

def player_state02(right, paired_or):
    if (paired_or&0xE0)==0 or (right&0xF0)==0xB0:
        return '0E9E_state03'
    return '0D5A_input_continue'

def player_state03(right, paired_or):
    if (paired_or&0xE0)==0:return 'RET_first'
    if (right&0xF0)==0xB0:return 'RET_B0'
    return '11E7_state02'  # 0744 suppresses E0 when C19C != 0

def egg_state13(center):
    cl=center&0xF0
    if cl==0x00:return 'RET_zero'
    if cl==0x90:return 'RET_90'
    return '16E3_continue'

def check(rom):
    assert len(rom)==131072
    assert hashlib.sha256(rom).hexdigest()==ROM_SHA
    spans={
      0x0D3E:'fd 46 08 fd 4e 06 cd a6 07 21 81 c2 7e 23 b6 e6 e0 ca 9e 0e cd 44 07 e6 f0 fe b0 ca 9e 0e',
      0x0E9E:'fd 36 01 03 3e 04 32 95 c2 af 32 96 c2 fd 77 0d fd 77 0e c9',
      0x11D2:'cd a6 07 e6 e0 c8 cd 44 07 e6 f0 fe b0 c8 fe e0 20 05 3a 9c c1 b7 c0 fd 36 01 02',
      0x16D4:'fd 46 08 fd 4e 06 cd 44 07 e6 f0 c8 fe 90 c8',
      0x16E3:'3a 86 c4 c6 08 fd 96 06 30 12 3a 5c c1 fe 3d',
    }
    for a,h in spans.items():
        expected=bytes.fromhex(h)
        assert rom[a:a+len(expected)]==expected,hex(a)
    for state,target in ((2,0x0D05),(3,0x0FEC),(0x13,0x162B)):
        p=0x1B5C+2*state
        assert int.from_bytes(rom[p:p+2],'little')==target
    lvl=rom[0x10000:0x101B8]
    assert hashlib.sha256(lvl).hexdigest()==LEVEL01_SHA
    def macro(x,y):
        b=lvl[y*8+x//2]
        return b>>4 if x%2==0 else b&15
    assert macro(11,36)==4
    assert macro(9,36)==5
    assert macro(2,9)==7
    return len(spans)

def vectors():
    classes=(0,0x20,0x40,0x60,0x70,0x80,0x90,0xA0,0xB0,0xC0,0xE0)
    for cls in classes:
        assert egg_state13(cls).startswith('RET') == (cls in (0,0x90))
        assert (player_state03(cls,0x20)=='RET_B0')==(cls==0xB0)
        assert (player_state02(cls,0x20)=='0E9E_state03')==(cls==0xB0)
    assert player_state02(0x20,0)=='0E9E_state03'
    assert player_state03(0x20,0)=='RET_first'
    assert player_state02(0xB0,0)=='0E9E_state03'
    assert player_state03(0xE0,0x20)=='11E7_state02'
    return len(classes)+4

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('rom',type=Path)
    n=check(p.parse_args().rom.read_bytes())
    m=vectors()
    print(f'PASS: ROM+Level01 SHA, {n} Z80 spans, 3 handler states, 3 source anchors, {m} vector groups')
