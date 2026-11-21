#!/usr/bin/env python3
"""Validate frame-indexed Gearsystem class40 actor state and terrain changes.

Run with capture JSON produced from a private original SMS ROM Gearsystem replay.
The initial name table was deliberately patched to class40; this is not proof
of natural access to the corresponding original Level01 cell.
"""
import argparse
import hashlib
import json
from pathlib import Path

ROM_SHA='4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310'

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('capture_json',type=Path)
    p.add_argument('--output',type=Path)
    a=p.parse_args()
    data=json.loads(a.capture_json.read_text())
    assert data['method']=='INSTRUMENTED_ROM_UNMODIFIED_VDP_PATCH'
    assert data['sha256']==ROM_SHA
    indexed={row['frame']:row for row in data['rows']}
    expected={1497:(0,0,0x40),1498:(0x24,64,0x40),
              1499:(0x24,63,0x60),1561:(0x24,1,0x60),
              1562:(0x25,0,0x00),1563:(0,0,0x40)}
    for frame,(state,timer,terrain) in expected.items():
        row=indexed[frame]
        assert (row['actor_state'],row['timer'])==(state,timer),(frame,row)
        assert row['classes']==[terrain]*4,(frame,row)
    assert indexed[1499]['words']==['6100']*4
    assert indexed[1562]['words']==['0130','0131','0132','0133']
    assert indexed[1563]['words']==['4108','4109','410A','410B']
    assert 1562-1498==64 and 1563-1562==1
    assert all(row['scroll']==0 for row in data['rows'])
    result={'result':'PASS','original_rom_sha256':ROM_SHA,
            'trace_sha256':hashlib.sha256(a.capture_json.read_bytes()).hexdigest(),
            'method':data['method'],'state24_timer':64,
            'class60_frame':1499,'class00_frame':1562,
            'class40_restored_frame':1563,'actor_freed_frame':1563,
            'important':'H12 permanent class40 removal is false on this exercised state25 path.'}
    print(json.dumps(result,indent=2))
    if a.output:a.output.write_text(json.dumps(result,indent=2)+'\n')

if __name__=='__main__':main()
