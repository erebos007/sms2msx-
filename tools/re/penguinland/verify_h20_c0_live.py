#!/usr/bin/env python3
"""Verify original-SMS C0 name-table animation and pause-aware timer phases.

Input is a private Gearsystem capture. ROM remains unchanged and private.
Initial visible macrocell was deliberately class-patched; this does not prove
a naturally reached original-Level01 class-C0 contact.
"""
import argparse
import hashlib
import json
from pathlib import Path

ROM_SHA='4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310'

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('capture',type=Path)
    p.add_argument('--output',type=Path)
    a=p.parse_args()
    obj=json.loads(a.capture.read_text())
    assert obj['method']=='INSTRUMENTED_VRAM_C0_CODE_EXECUTED'
    assert obj['romsha']==ROM_SHA
    frames={row['frame']:row for row in obj['frames']}
    expected={
       1497:(0xC0,['C104','C105','C106','C107'],'0000'),
       1498:(0xC0,['C104','C105','C106','C107'],'8601'),
       1499:(0x60,['6120','6121','6122','6123'],'8510'),
       1515:(0x60,['6124','6125','6126','6127'],'8410'),
       1531:(0x60,['6128','6129','612A','612B'],'8310'),
       1547:(0x00,['012C','012D','012E','012F'],'8210'),
       1572:(0x00,['0130','0131','0132','0133'],'8110'),
       1588:(0x00,['0130','0131','0132','0133'],'0000'),
    }
    for fr,(cl,words,tag_and_timer) in expected.items():
        r=frames[fr]
        assert r['classes']==[cl]*4,(fr,r)
        assert r['words']==words,(fr,r)
        assert r['queue'].startswith(tag_and_timer),(fr,r)
    assert frames[1498]['queue'][4:8]=='ac7a' # 3AAC | 4000
    pauses=list(range(1559,1568))
    for fr in pauses:
        assert frames[fr]['scroll']==1 and frames[fr]['queue'].startswith('8204')
    assert frames[1558]['scroll']==0 and frames[1568]['scroll']==0
    assert 1572-1499==64+9
    assert 1588-1499==80+9
    summary={'result':'PASS','rom_sha256':ROM_SHA,
             'trace_sha256':hashlib.sha256(a.capture.read_bytes()).hexdigest(),
             'method':obj['method'],'event_queued_frame':1498,
             'first_C0_to_60_frame':1499,'first_class00_frame':1547,
             'final_class00_variant_frame':1572,'queue_freed_frame':1588,
             'scroll_service_paused_frames':pauses}
    print(json.dumps(summary,indent=2))
    if a.output:a.output.write_text(json.dumps(summary,indent=2)+'\n')

if __name__=='__main__':main()
