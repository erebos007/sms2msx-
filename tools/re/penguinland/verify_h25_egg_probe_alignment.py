#!/usr/bin/env python3
"""Correlate H22 natural egg coordinates and H23 changing 2x2 terrain words.

This is a ROM-hash-gated offline analysis of existing *natural* emulator traces,
not a fresh Z80 stepping experiment and not a causal proof.
"""
import argparse
import hashlib
import json
from pathlib import Path

ROM='4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310'
MOVIE='ccfc9f63a3fb85e156c19f01dd16f224dd2b9c8dd295bb5e8d0e41c99b617ac2'

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('rom',type=Path)
    p.add_argument('h22_replay',type=Path)
    p.add_argument('h23_perframe',type=Path)
    p.add_argument('--output',type=Path)
    a=p.parse_args()
    r=a.rom.read_bytes()
    rep=json.loads(a.h22_replay.read_text())
    cap=json.loads(a.h23_perframe.read_text())
    assert len(r)==131072 and hashlib.sha256(r).hexdigest()==ROM
    assert rep['rom_sha256']==cap['rom_sha256']==ROM
    assert rep['movie_sha256']==cap['movie_sha256']==MOVIE
    # Original state12 paired 07A6 probes at 1525; zero test at 1532.
    assert r[0x1525:0x1532]==bytes.fromhex('fd 46 08 fd 4e 06 c5 cd a6 07 e6 e0 c1')
    assert r[0x1532:0x1535]==bytes.fromhex('ca ee 15')
    assert r[0x1613:0x1617]==bytes.fromhex('fd 36 01 13')
    for frame in (2673,2808,2809,2900):
        obs=next(x for x in rep['captures'] if x['frame']==frame)
        assert obs['egg']['x']==0x6740 and obs['egg']['y']==0x5000
    ix=0x6740>>8
    assert (ix-5,ix+5)==(98,108)
    # The natural name-word block begins at row 10, column 12.
    target=0x3A98
    assert (target-0x3800)//64==10 and ((target-0x3800)%64)//2==12
    assert [((target&~63)+((x>>3)*2)) for x in (98,108)]==[0x3A98,0x3A9A]
    rows={x['frame']:x for x in cap['frames']}
    assert rows[2858]['words']==['6128','6129','612A','612B']
    assert rows[2859]['words']==['012C','012D','012E','012F']
    assert [rows[x]['egg_state'] for x in (2858,2859,2875,2876)]==[0x12,0x13,0x13,0x12]
    phases=[]
    for frame in (2858,2859):
        classes=[(int(w,16)>>8)&0xE0 for w in rows[frame]['words'][:2]]
        phases.append({'frame':frame,'classes':classes,'paired_or_and_E0':classes[0]|classes[1],
                       'egg_state':rows[frame]['egg_state']})
    assert [x['paired_or_and_E0'] for x in phases]==[0x60,0]
    out={'result':'PASS','rom_sha256':ROM,'movie_sha256':MOVIE,
         'h22_sha256':hashlib.sha256(a.h22_replay.read_bytes()).hexdigest(),
         'h23_sha256':hashlib.sha256(a.h23_perframe.read_bytes()).hexdigest(),
         'egg_x_fixed':'6740h','egg_y_fixed':'5000h',
         'two_probe_addresses':['3A98h','3A9Ah'],'phases':phases,
         'caveat':'Spatial-temporal inference; no original PC=1532 breakpoint trace or counterfactual.'}
    if a.output:a.output.write_text(json.dumps(out,indent=2)+'\n')
    print(json.dumps(out,indent=2))

if __name__=='__main__':
    main()
