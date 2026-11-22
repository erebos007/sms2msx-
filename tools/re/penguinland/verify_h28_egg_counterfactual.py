#!/usr/bin/env python3
"""Validate original-SMS H28 checkpointed egg class counterfactual and Z80 branch."""
import argparse,hashlib,json
from pathlib import Path

ROM_SHA='4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310'
MOVIE_SHA='ccfc9f63a3fb85e156c19f01dd16f224dd2b9c8dd295bb5e8d0e41c99b617ac2'
CK_SHA='7369d0aa27738807cebcbaaf79febc5139d0a8d9c88bf92f5a9eb63ba0cb51a6'
def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('rom',type=Path)
    p.add_argument('counterfactual_json',type=Path)
    p.add_argument('z80_branch_json',type=Path)
    a=p.parse_args()
    rom=a.rom.read_bytes();c=json.loads(a.counterfactual_json.read_text())
    b=json.loads(a.z80_branch_json.read_text())
    assert len(rom)==131072 and hashlib.sha256(rom).hexdigest()==ROM_SHA
    assert c['rom_sha256']==ROM_SHA and c['movie_sha256']==MOVIE_SHA
    assert c['checkpoint_sha256']==CK_SHA
    assert rom[0x1525:0x1535].hex()=='fd4608fd4e06c5cda607e6e0c1caee15'
    assert c['baseline']['PC']=='00D4' and c['baseline']['egg_state']==0x12
    assert list(c['baseline']['words'].values())==['6128','6129','612A','612B']
    hit=c['breakpoint']
    assert hit['cpu']['PC']=='1525' and hit['before']['egg_state']==0x12
    assert list(hit['before']['words'].values())==['012C','012D','012E','012F']
    assert list(c['controlled_mid_frame']['words'].values())==['612C','612D','012E','012F']
    assert c['experiments'][0]['step']['frames_executed']==1
    assert c['experiments'][0]['state']['egg_state']==0x12
    assert c['experiments'][0]['state']['words']['3A98']=='612C'
    for name,af,target in (('normal','0054','15EE'),('retain60','6034','1535')):
        q=b[name]
        assert q['z80_before']['PC']=='1532'
        assert q['z80_before']['AF']==af
        assert q['z80_after_jump']['PC']==target
    assert (int(b['normal']['z80_before']['AF'],16)&0x40)==0x40
    assert (int(b['retain60']['z80_before']['AF'],16)&0x40)==0
    print('PASS H28: original SMS checkpoint2858, normal 12→13, retain60 stays12; Z80 JP Z taken vs not-taken')
    print('counterfactual_sha256',hashlib.sha256(a.counterfactual_json.read_bytes()).hexdigest())
    print('branch_sha256',hashlib.sha256(a.z80_branch_json.read_bytes()).hexdigest())
if __name__=='__main__':main()
