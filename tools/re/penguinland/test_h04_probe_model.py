#!/usr/bin/env python3
"""Synthetic branch-vector checks for original SMS 0744 / 07A6 / 07CB / 07E5.
Not a hardware emulator or a ROM verification. VDP name-class sampling is injected.
"""
from dataclasses import dataclass, field

@dataclass
class VDP:
    attrs: dict
    c19c: int = 0
    c2a6: int = 0
    reads: list = field(default_factory=list)
    def query(self, x, y):
        x, y = x & 255, y & 255
        if y >= 0xC0:
            return 0
        self.reads.append((x,y))
        a = self.attrs.get((x,y),0) & 0xF0
        if a == 0xE0:
            self.c2a6=0xE0
            if self.c19c:
                return 0
        return a

def probe_a6(v,x,y):
    a = v.query(x-5,y)
    b = v.query(x+5,y)
    return a,b,a|b

def probe_e5(v,x,y):
    # The interior entry starts at DEC C with B supplied by caller.
    a = v.query(x,y-1)
    b = v.query(x,y-13)
    return a,b,a|b

def probe_cb(v,x,y,subtype,vel_high):
    # 0828h indexed offsets for the three documented actor types
    t=(0xFA,0xF7,0x3E)[subtype]
    if not (vel_high & 0x80):
        t=(-t)&255
    return probe_e5(v,(x+t)&255,y)

def test():
    # A6 is two independent horizontal probes, even when Y is unchanged.
    v=VDP({(35,70):0x20,(45,70):0x40})
    assert probe_a6(v,40,70)==(0x20,0x40,0x60)
    assert v.reads==[(35,70),(45,70)]
    # Player state-04 uses only C281, egg state-13 uses OR: synthetic class branch.
    v=VDP({(106,79):0x20,(106,67):0x00})
    p=probe_cb(v,100,80,0,0) # FAh negated -> +6
    assert p==(0x20,0,0x20) and (p[0]&0xE0)!=0
    assert v.reads==[(106,79),(106,67)]
    v=VDP({(91,79):0x00,(91,67):0x40})
    e=probe_cb(v,100,80,1,0x80) # F7h=-9
    assert e==(0,0x40,0x40) and (e[0]&0xE0)==0 and (e[2]&0xE0)!=0
    # 07E5 must consume caller B, and may sample two distinct tile rows.
    v=VDP({(77,99):0x00,(77,87):0x60})
    assert probe_e5(v,77,100)==(0,0x60,0x60)
    assert v.reads==[(77,99),(77,87)]
    # E0 side-effect is recorded even when C19C hides the class value.
    v=VDP({(35,70):0xE0,(45,70):0x00},c19c=1)
    assert probe_a6(v,40,70)==(0,0,0) and v.c2a6==0xE0
    # Out-of-bound Y returns zero without reading VRAM.
    v=VDP({(77,192):0xE0})
    assert v.query(77,192)==0 and not v.reads and v.c2a6==0
    # Direction switch changes X probe: player subtype 0, reverse velocity.
    v=VDP({(94,79):0x80,(94,67):0})
    assert probe_cb(v,100,80,0,0x80)==(0x80,0,0x80)
    assert v.reads[0]==(94,79)
    print('PASS: 7 synthetic vector groups, 0744/A6/CB/E5 branch probes')

if __name__=='__main__': test()
